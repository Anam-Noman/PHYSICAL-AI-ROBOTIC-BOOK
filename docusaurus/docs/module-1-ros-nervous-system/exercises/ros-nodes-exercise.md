---
title: ROS Nodes Exercise
sidebar_position: 5
---

# ROS Nodes Exercise

## Objective

In this exercise, you will create a ROS 2 system that simulates a simple humanoid robot performing basic tasks. You'll practice creating multiple nodes that communicate with each other using different communication patterns.

## Prerequisites

- Completed Week 1-2 of Module 1
- Working ROS 2 Humble installation
- Basic understanding of Python and rclpy

## Task Description

Create a ROS 2 system for a humanoid robot that includes the following components:

1. A sensor node that publishes the robot's state (position, battery level, etc.)
2. A controller node that receives state information and sends movement commands
3. A service that accepts high-level tasks (e.g., "move forward", "turn left")
4. A visualization node that displays the robot's status

## Implementation Steps

### Step 1: Create the Package

First, create a new package for this exercise:

```bash
cd ~/physical_ai_ws/src
ros2 pkg create --build-type ament_python robot_exercise --dependencies rclpy std_msgs example_interfaces geometry_msgs sensor_msgs
```

### Step 2: Create Custom Messages (Optional)

Create a custom message for robot state:

In `robot_exercise/robot_exercise/RobotState.msg`:
```text
float64 x_position
float64 y_position
float64 battery_level
string status
bool is_moving
```

Update package.xml and CMakeLists.txt to include message generation (similar to the example in week 3-5).

### Step 3: Implement the Sensor Node

Create `robot_exercise/robot_exercise/sensor_node.py`:

```python
import rclpy
from rclpy.node import Node
from std_msgs.msg import String
from geometry_msgs.msg import Point
import random

class RobotSensorNode(Node):
    def __init__(self):
        super().__init__('robot_sensor_node')
        
        # Create publishers
        self.state_publisher = self.create_publisher(String, 'robot_state', 10)
        
        # Set up a timer to publish state periodically
        self.timer = self.create_timer(1.0, self.publish_robot_state)
        
        # Initialize robot state
        self.position = Point()
        self.position.x = 0.0
        self.position.y = 0.0
        self.battery_level = 100.0
        self.status = "idle"
        self.is_moving = False
        
        self.get_logger().info("Robot Sensor Node initialized")

    def publish_robot_state(self):
        # Simulate changing robot state
        state_msg = String()
        state_msg.data = f"POS:({self.position.x:.2f},{self.position.y:.2f}) BATT:{self.battery_level:.1f}% STATUS:{self.status}"
        
        self.state_publisher.publish(state_msg)
        self.get_logger().info(f"Published: {state_msg.data}")

def main(args=None):
    rclpy.init(args=args)
    node = RobotSensorNode()
    rclpy.spin(node)
    node.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
```

### Step 4: Implement the Controller Node

Create `robot_exercise/robot_exercise/controller_node.py`:

```python
import rclpy
from rclpy.node import Node
from std_msgs.msg import String
from geometry_msgs.msg import Twist

class RobotControllerNode(Node):
    def __init__(self):
        super().__init__('robot_controller_node')
        
        # Create subscriber to receive robot state
        self.state_subscriber = self.create_subscription(
            String,
            'robot_state',
            self.state_callback,
            10
        )
        
        # Create publisher for movement commands
        self.cmd_publisher = self.create_publisher(Twist, 'cmd_vel', 10)
        
        # Create timer to send commands
        self.timer = self.create_timer(0.5, self.send_command)
        
        self.current_state = None
        self.command = Twist()
        
        self.get_logger().info("Robot Controller Node initialized")

    def state_callback(self, msg):
        self.current_state = msg.data
        self.get_logger().info(f"Received state: {self.current_state}")

    def send_command(self):
        # Send a movement command (for now, just move forward)
        self.command.linear.x = 0.5  # Move forward at 0.5 m/s
        self.command.angular.z = 0.0  # No rotation
        self.cmd_publisher.publish(self.command)
        self.get_logger().info(f"Sent command: linear.x={self.command.linear.x}, angular.z={self.command.angular.z}")

def main(args=None):
    rclpy.init(args=args)
    node = RobotControllerNode()
    rclpy.spin(node)
    node.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
```

### Step 5: Implement the Task Service Server

Create `robot_exercise/robot_exercise/task_server.py`:

```python
import rclpy
from rclpy.node import Node
from example_interfaces.srv import Trigger

class TaskServer(Node):
    def __init__(self):
        super().__init__('task_server')
        
        # Create a service
        self.srv = self.create_service(Trigger, 'execute_task', self.execute_task_callback)
        
        self.get_logger().info("Task Server initialized")

    def execute_task_callback(self, request, response):
        # In a real implementation, this would execute the requested task
        self.get_logger().info("Executing task...")
        
        # For this example, just return success
        response.success = True
        response.message = "Task completed successfully"
        
        return response

def main(args=None):
    rclpy.init(args=args)
    node = TaskServer()
    rclpy.spin(node)
    node.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
```

### Step 6: Create Launch File

Create a launch directory and file:

```bash
mkdir -p ~/physical_ai_ws/src/robot_exercise/launch
```

Create `robot_exercise/launch/robot_exercise.launch.py`:

```python
from launch import LaunchDescription
from launch_ros.actions import Node

def generate_launch_description():
    return LaunchDescription([
        Node(
            package='robot_exercise',
            executable='sensor_node',
            name='robot_sensor_node',
            output='screen'
        ),
        Node(
            package='robot_exercise',
            executable='controller_node',
            name='robot_controller_node',
            output='screen'
        ),
        Node(
            package='robot_exercise',
            executable='task_server',
            name='task_server',
            output='screen'
        )
    ])
```

### Step 7: Update setup.py

Update the package's setup.py to include the executables:

```python
import os
from glob import glob
from setuptools import setup

package_name = 'robot_exercise'

setup(
    name=package_name,
    version='0.0.0',
    packages=[package_name],
    data_files=[
        ('share/ament_index/resource_index/packages',
            ['resource/' + package_name]),
        ('share/' + package_name, ['package.xml']),
        # Include our launch files
        (os.path.join('share', package_name, 'launch'), glob('launch/*.launch.py')),
    ],
    install_requires=['setuptools'],
    zip_safe=True,
    maintainer='Your Name',
    maintainer_email='your.email@example.com',
    description='Robot exercise for Module 1',
    license='Apache License 2.0',
    tests_require=['pytest'],
    entry_points={
        'console_scripts': [
            'sensor_node = robot_exercise.sensor_node:main',
            'controller_node = robot_exercise.controller_node:main',
            'task_server = robot_exercise.task_server:main',
        ],
    },
)
```

### Step 8: Build and Run

```bash
cd ~/physical_ai_ws
colcon build --packages-select robot_exercise
source install/setup.bash
ros2 launch robot_exercise robot_exercise.launch.py
```

## Exercise Questions

1. Explain the role of each node in your system.
2. How do the nodes communicate with each other?
3. What happens if the sensor node stops publishing messages?
4. How would you modify the system to make the robot move in a square pattern?

## Bonus Tasks

1. Add collision detection to the controller node
2. Create a service client that calls the task server
3. Add a parameter to control the robot's speed

## Assessment Criteria

- Correctly implements publisher-subscriber pattern
- Properly uses services for task execution
- Nodes communicate effectively
- Code is well-organized and documented
- System runs without errors

## Submission

Submit your complete package with:
- All source code files
- Launch file
- README with instructions for running your system
- Answers to the exercise questions

This exercise demonstrates your understanding of ROS 2 fundamentals and prepares you for more complex systems in the upcoming modules.