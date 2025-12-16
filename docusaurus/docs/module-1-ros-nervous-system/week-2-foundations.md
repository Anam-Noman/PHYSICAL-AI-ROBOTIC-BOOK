---
title: Week 2 - ROS 2 Foundations
sidebar_position: 3
---

# Week 2: ROS 2 Foundations

## Learning Objectives

By the end of this week, you will:

- Understand the core concepts of ROS 2: nodes, packages, and workspaces
- Create and run custom ROS 2 nodes
- Implement publisher/subscriber communication
- Create and use service clients and servers
- Use launch files to manage complex systems
- Implement basic robot controllers using rclpy

## Core ROS 2 Concepts

### Nodes

A node is a process that performs computation. Multiple nodes are usually used to compose a ROS 2 system. Each node is designed to perform specific, modular goals. These nodes can be written in different programming languages and multiple nodes of the same or different types can run simultaneously.

Nodes in ROS 2 are created using client libraries like:
- `rclcpp` for C++
- `rclpy` for Python

### Packages

Packages are the fundamental building blocks of ROS 2. A package contains:
- Source code (C++ and/or Python)
- Launch files
- Configuration files
- Documentation
- Tests
- Package manifest (package.xml)

### Workspaces

A workspace is a directory with a specific structure that contains ROS 2 packages. The recommended structure is:

```
workspace_folder/        -- WORKSPACE
  src/                   -- SOURCE SPACE
    package_1/
      CMakeLists.txt
      package.xml
      ...
    package_2/
      CMakeLists.txt
      package.xml
      ...
```

## Creating Your First Node

Let's create a simple ROS 2 package and a basic node.

### 1. Creating a Package

```bash
cd ~/physical_ai_ws/src
ros2 pkg create --build-type ament_python my_robot_tutorials --dependencies rclpy std_msgs
cd ~/physical_ai_ws
colcon build --packages-select my_robot_tutorials
source install/setup.bash
```

### 2. Creating a Publisher Node

Create a Python file in your package:

```python
# my_robot_tutorials/my_robot_tutorials/simple_publisher.py
import rclpy
from rclpy.node import Node
from std_msgs.msg import String

class SimplePublisher(Node):

    def __init__(self):
        super().__init__('simple_publisher')
        self.publisher_ = self.create_publisher(String, 'robot_status', 10)
        timer_period = 0.5  # seconds
        self.timer = self.create_timer(timer_period, self.timer_callback)
        self.i = 0

    def timer_callback(self):
        msg = String()
        msg.data = f'Hello Robot {self.i}'
        self.publisher_.publish(msg)
        self.get_logger().info(f'Publishing: "{msg.data}"')
        self.i += 1

def main(args=None):
    rclpy.init(args=args)
    simple_publisher = SimplePublisher()
    rclpy.spin(simple_publisher)
    simple_publisher.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
```

### 3. Adding the Executable to setup.py

Edit the package's setup.py file to make the node executable:

```python
# Add to entry_points in setup.py
entry_points={
    'console_scripts': [
        'simple_publisher = my_robot_tutorials.simple_publisher:main',
    ],
},
```

### 4. Building and Running

```bash
cd ~/physical_ai_ws
colcon build --packages-select my_robot_tutorials
source install/setup.bash
ros2 run my_robot_tutorials simple_publisher
```

## Publisher-Subscriber Communication

The publisher-subscriber pattern is the most common communication pattern in ROS 2. Publishers send data over topics, and subscribers receive data from topics. This is a many-to-many relationship, meaning multiple publishers can publish to the same topic, and multiple subscribers can listen to the same topic.

### Creating a Subscriber

```python
# my_robot_tutorials/my_robot_tutorials/simple_subscriber.py
import rclpy
from rclpy.node import Node
from std_msgs.msg import String

class SimpleSubscriber(Node):

    def __init__(self):
        super().__init__('simple_subscriber')
        self.subscription = self.create_subscription(
            String,
            'robot_status',
            self.listener_callback,
            10)
        self.subscription  # prevent unused variable warning

    def listener_callback(self, msg):
        self.get_logger().info(f'I heard: "{msg.data}"')

def main(args=None):
    rclpy.init(args=args)
    simple_subscriber = SimpleSubscriber()
    rclpy.spin(simple_subscriber)
    simple_subscriber.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
```

### Running Publisher and Subscriber

Terminal 1:
```bash
ros2 run my_robot_tutorials simple_publisher
```

Terminal 2:
```bash
ros2 run my_robot_tutorials simple_subscriber
```

## Services: Request-Response Communication

Services implement a request-response pattern, which is appropriate for infrequent, blocking communication.

### Creating a Service Server

```python
# my_robot_tutorials/my_robot_tutorials/add_two_ints_server.py
import rclpy
from rclpy.node import Node
from example_interfaces.srv import AddTwoInts

class AddTwoIntsServer(Node):

    def __init__(self):
        super().__init__('add_two_ints_server')
        self.srv = self.create_service(AddTwoInts, 'add_two_ints', self.add_two_ints_callback)

    def add_two_ints_callback(self, request, response):
        response.sum = request.a + request.b
        self.get_logger().info(f'Incoming request\na: {request.a}, b: {request.b}')
        return response

def main(args=None):
    rclpy.init(args=args)
    add_two_ints_server = AddTwoIntsServer()
    rclpy.spin(add_two_ints_server)
    rclpy.shutdown()

if __name__ == '__main__':
    main()
```

### Creating a Service Client

```python
# my_robot_tutorials/my_robot_tutorials/add_two_ints_client.py
import sys
import rclpy
from rclpy.node import Node
from example_interfaces.srv import AddTwoInts

class AddTwoIntsClient(Node):

    def __init__(self):
        super().__init__('add_two_ints_client')
        self.cli = self.create_client(AddTwoInts, 'add_two_ints')
        while not self.cli.wait_for_service(timeout_sec=1.0):
            self.get_logger().info('service not available, waiting again...')
        self.req = AddTwoInts.Request()

    def send_request(self, a, b):
        self.req.a = a
        self.req.b = b
        self.future = self.cli.call_async(self.req)
        rclpy.spin_until_future_complete(self, self.future)
        return self.future.result()

def main():
    rclpy.init()

    client = AddTwoIntsClient()
    response = client.send_request(int(sys.argv[1]), int(sys.argv[2]))

    client.get_logger().info(f'Result of add_two_ints: {response.sum}')

    client.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
```

### Running the Service

Terminal 1:
```bash
ros2 run my_robot_tutorials add_two_ints_server
```

Terminal 2:
```bash
ros2 run my_robot_tutorials add_two_ints_client 2 3
```

## Actions: Goal-Based Communication

Actions are appropriate for long-running tasks that have status, feedback, and result. They implement a goal-result-feedback pattern.

## Launch Files

Launch files allow you to start multiple nodes with a single command and configure their parameters.

Create a launch directory in your package:
```bash
mkdir -p ~/physical_ai_ws/src/my_robot_tutorials/launch
```

Create a launch file:
```python
# my_robot_tutorials/launch/simple_demo.launch.py
from launch import LaunchDescription
from launch_ros.actions import Node

def generate_launch_description():
    return LaunchDescription([
        Node(
            package='my_robot_tutorials',
            executable='simple_publisher',
            name='publisher',
            output='screen'
        ),
        Node(
            package='my_robot_tutorials',
            executable='simple_subscriber',
            name='subscriber',
            output='screen'
        )
    ])
```

Run the launch file:
```bash
cd ~/physical_ai_ws
colcon build --packages-select my_robot_tutorials
source install/setup.bash
ros2 launch my_robot_tutorials simple_demo.launch.py
```

## Practice Exercises

### Exercise 1: Publisher-Subscriber System
Create a system where:
1. A publisher sends the robot's current position (x, y coordinates)
2. A subscriber receives the position and logs it
3. The subscriber calculates and logs the distance from origin

### Exercise 2: Service-Based Robot Control
Create a service that accepts robot movement commands (forward, turn left, turn right) and returns whether the command was executed successfully.

### Exercise 3: Launch File Management
Create a launch file that starts:
1. A position publisher
2. A position subscriber
3. A robot control service
4. Set parameters for each node using the launch file

## Assignment: Basic Robot Controller

Create a ROS 2 package with:
1. A publisher that sends robot sensor data
2. A subscriber that processes this data
3. A service that allows external control of the robot
4. A launch file that starts all components
5. A README with instructions for running your system

Submit your package with all necessary files and a demonstration of it working.

## Summary

In this week, you've learned core ROS 2 concepts and built your first ROS 2 packages with:
- Publisher-subscriber communication
- Service-based request-response communication
- Launch files for system management
- Basic Python nodes using rclpy

Next week, we'll dive deeper into ROS 2 with more advanced concepts and begin working with URDF models.

## Additional Resources

- [ROS 2 Nodes and Parameters Tutorial](https://docs.ros.org/en/humble/Tutorials/Beginner-Client-Libraries/Single-Package-Define-And-Use-Parameters.html)
- [ROS 2 Publisher/Subscriber Tutorial](https://docs.ros.org/en/humble/Tutorials/Beginner-Client-Libraries/Writing-A-Simple-Py-Publisher-And-Subscriber.html)
- [ROS 2 Service/Client Tutorial](https://docs.ros.org/en/humble/Tutorials/Beginner-Client-Libraries/Writing-A-Simple-Py-Service-And-Client.html)