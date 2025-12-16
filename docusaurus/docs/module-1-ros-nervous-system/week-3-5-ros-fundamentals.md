---
title: Week 3-5 - ROS 2 Fundamentals Deep Dive
sidebar_position: 4
---

# Week 3-5: ROS 2 Fundamentals Deep Dive

## Learning Objectives

By the end of these weeks, you will:

- Understand and implement advanced ROS 2 communication patterns
- Create and work with custom message types
- Implement robot controllers using rclpy
- Create and work with URDF (Unified Robot Description Format) models
- Use ROS 2 tools for debugging and introspection
- Integrate Python with ROS 2 for AI/ML applications

## Advanced Communication Patterns

### Custom Message Types

While ROS 2 comes with many predefined message types, you'll often need to create your own for specific applications.

#### Creating Custom Messages

Let's create a custom message to represent a humanoid robot joint state:

1. Create a `msg` directory in your package:
```bash
mkdir -p ~/physical_ai_ws/src/my_robot_tutorials/msg
```

2. Create the message definition file:
```text
# my_robot_tutorials/msg/HumanoidJointState.msg
string name  # joint name
float64 position  # joint position in radians
float64 velocity  # joint velocity in rad/s
float64 effort  # joint effort in N⋅m
```

3. Update your package.xml to include the message generation dependency:
```xml
<build_depend>rosidl_default_generators</build_depend>
<exec_depend>rosidl_default_runtime</exec_depend>
<member_of_group>rosidl_interface_packages</member_of_group>
```

4. Update your setup.py to generate the messages:
```python
from setuptools import setup
from glob import glob
import os

package_name = 'my_robot_tutorials'

setup(
    name=package_name,
    version='0.0.0',
    packages=[package_name],
    data_files=[
        ('share/ament_index/resource_index/packages',
            ['resource/' + package_name]),
        ('share/' + package_name, ['package.xml']),
        # Include our message definitions
        (os.path.join('share', package_name, 'msg'), glob('msg/*.msg')),
    ],
    # ... other setup parameters
    # Add these to enable message generation
    install_requires=['setuptools'],
    zip_safe=True,
    maintainer='Your Name',
    maintainer_email='your.email@example.com',
    description='Examples for the Physical AI curriculum',
    license='Apache License 2.0',
    tests_require=['pytest'],
    entry_points={
        'console_scripts': [
            'simple_publisher = my_robot_tutorials.simple_publisher:main',
            'simple_subscriber = my_robot_tutorials.simple_subscriber:main',
        ],
    },
)
```

5. In your CMakeLists.txt, add:
```cmake
find_package(rosidl_default_generators REQUIRED)

rosidl_generate_interfaces(${PROJECT_NAME}
  "msg/HumanoidJointState.msg"
)
```

### Actions: Long-Running Tasks

Actions are appropriate for long-running tasks with goal, feedback, and result. Let's create an action to make the robot walk to a specific position:

1. Create an `action` directory:
```bash
mkdir -p ~/physical_ai_ws/src/my_robot_tutorials/action
```

2. Create the action definition:
```text
# my_robot_tutorials/action/WalkToPosition.action
# Define the goal (input)
float64 x
float64 y
float64 tolerance
---
# Define the result (output)
bool success
string message
float64 distance_traveled
---
# Define the feedback (intermediate status)
float64 current_x
float64 current_y
float64 remaining_distance
```

## Robot Controllers with rclpy

Let's create a more sophisticated robot controller that demonstrates various ROS 2 concepts:

### Joint Position Controller

```python
# my_robot_tutorials/my_robot_tutorials/joint_controller.py
import rclpy
from rclpy.node import Node
from std_msgs.msg import Float64MultiArray
from sensor_msgs.msg import JointState
from control_msgs.msg import JointTrajectoryControllerState
from trajectory_msgs.msg import JointTrajectory, JointTrajectoryPoint
import math

class JointController(Node):
    def __init__(self):
        super().__init__('joint_controller')
        
        # Publisher for joint commands
        self.joint_cmd_publisher = self.create_publisher(
            JointTrajectory, 
            '/joint_trajectory_controller/joint_trajectory', 
            10
        )
        
        # Subscriber for current joint states
        self.joint_state_subscriber = self.create_subscription(
            JointState,
            '/joint_states',
            self.joint_state_callback,
            10
        )
        
        # Timer to send commands periodically
        self.timer = self.create_timer(0.1, self.timer_callback)
        
        # Initialize target positions
        self.target_positions = [0.0, 0.0, 0.0, 0.0]  # Example for 4 joints
        self.joint_names = ['joint1', 'joint2', 'joint3', 'joint4']
        
    def joint_state_callback(self, msg):
        self.get_logger().info(f'Current joint positions: {msg.position}')
        
    def timer_callback(self):
        # Create trajectory message
        traj_msg = JointTrajectory()
        traj_msg.joint_names = self.joint_names
        
        # Create trajectory point
        point = JointTrajectoryPoint()
        point.positions = self.target_positions
        point.time_from_start.sec = 1  # Reach position in 1 second
        
        traj_msg.points.append(point)
        
        # Publish the trajectory
        self.joint_cmd_publisher.publish(traj_msg)
        self.get_logger().info(f'Published joint trajectory: {self.target_positions}')

def main(args=None):
    rclpy.init(args=args)
    joint_controller = JointController()
    rclpy.spin(joint_controller)
    joint_controller.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
```

## URDF (Unified Robot Description Format)

URDF is an XML format for representing a robot model. It defines the robot's physical structure, including links, joints, inertial properties, and visual/collision models.

### Creating a Basic Humanoid URDF

Let's create a simple humanoid model with legs, torso, arms, and head:

```xml
<!-- ros-workspaces/module_1_basics_ws/urdf/basic_humanoid.urdf -->
<?xml version="1.0"?>
<robot name="basic_humanoid">
  
  <!-- Base link -->
  <link name="base_link">
    <visual>
      <geometry>
        <box size="0.1 0.1 0.1"/>
      </geometry>
      <material name="gray">
        <color rgba="0.5 0.5 0.5 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <box size="0.1 0.1 0.1"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="1.0"/>
      <inertia ixx="0.01" ixy="0.0" ixz="0.0" iyy="0.01" iyz="0.0" izz="0.01"/>
    </inertial>
  </link>

  <!-- Torso -->
  <link name="torso">
    <visual>
      <geometry>
        <box size="0.2 0.1 0.4"/>
      </geometry>
      <material name="blue">
        <color rgba="0.0 0.0 1.0 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <box size="0.2 0.1 0.4"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="2.0"/>
      <inertia ixx="0.02" ixy="0.0" ixz="0.0" iyy="0.02" iyz="0.0" izz="0.02"/>
    </inertial>
  </link>

  <joint name="base_to_torso" type="fixed">
    <parent link="base_link"/>
    <child link="torso"/>
    <origin xyz="0 0 0.3"/>
  </joint>

  <!-- Head -->
  <link name="head">
    <visual>
      <geometry>
        <sphere radius="0.1"/>
      </geometry>
      <material name="pink">
        <color rgba="1.0 0.5 0.5 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <sphere radius="0.1"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="0.5"/>
      <inertia ixx="0.001" ixy="0.0" ixz="0.0" iyy="0.001" iyz="0.0" izz="0.001"/>
    </inertial>
  </link>

  <joint name="torso_to_head" type="fixed">
    <parent link="torso"/>
    <child link="head"/>
    <origin xyz="0 0 0.3"/>
  </joint>

  <!-- Left Arm -->
  <link name="left_upper_arm">
    <visual>
      <geometry>
        <capsule length="0.2" radius="0.05"/>
      </geometry>
      <material name="green">
        <color rgba="0.0 1.0 0.0 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <capsule length="0.2" radius="0.05"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="0.5"/>
      <inertia ixx="0.001" ixy="0.0" ixz="0.0" iyy="0.001" iyz="0.0" izz="0.001"/>
    </inertial>
  </link>

  <joint name="torso_to_left_upper_arm" type="revolute">
    <parent link="torso"/>
    <child link="left_upper_arm"/>
    <origin xyz="0.15 0 0.1"/>
    <axis xyz="0 1 0"/>
    <limit lower="-1.57" upper="1.57" effort="100" velocity="1"/>
  </joint>

  <link name="left_lower_arm">
    <visual>
      <geometry>
        <capsule length="0.2" radius="0.04"/>
      </geometry>
      <material name="green">
        <color rgba="0.0 1.0 0.0 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <capsule length="0.2" radius="0.04"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="0.3"/>
      <inertia ixx="0.001" ixy="0.0" ixz="0.0" iyy="0.001" iyz="0.0" izz="0.001"/>
    </inertial>
  </link>

  <joint name="left_upper_arm_to_lower_arm" type="revolute">
    <parent link="left_upper_arm"/>
    <child link="left_lower_arm"/>
    <origin xyz="0 0 -0.2"/>
    <axis xyz="0 1 0"/>
    <limit lower="-1.57" upper="1.57" effort="100" velocity="1"/>
  </joint>

  <!-- Right Arm (mirror of left arm) -->
  <link name="right_upper_arm">
    <visual>
      <geometry>
        <capsule length="0.2" radius="0.05"/>
      </geometry>
      <material name="green">
        <color rgba="0.0 1.0 0.0 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <capsule length="0.2" radius="0.05"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="0.5"/>
      <inertia ixx="0.001" ixy="0.0" ixz="0.0" iyy="0.001" iyz="0.0" izz="0.001"/>
    </inertial>
  </link>

  <joint name="torso_to_right_upper_arm" type="revolute">
    <parent link="torso"/>
    <child link="right_upper_arm"/>
    <origin xyz="-0.15 0 0.1"/>
    <axis xyz="0 1 0"/>
    <limit lower="-1.57" upper="1.57" effort="100" velocity="1"/>
  </joint>

  <link name="right_lower_arm">
    <visual>
      <geometry>
        <capsule length="0.2" radius="0.04"/>
      </geometry>
      <material name="green">
        <color rgba="0.0 1.0 0.0 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <capsule length="0.2" radius="0.04"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="0.3"/>
      <inertia ixx="0.001" ixy="0.0" ixz="0.0" iyy="0.001" iyz="0.0" izz="0.001"/>
    </inertial>
  </link>

  <joint name="right_upper_arm_to_lower_arm" type="revolute">
    <parent link="right_upper_arm"/>
    <child link="right_lower_arm"/>
    <origin xyz="0 0 -0.2"/>
    <axis xyz="0 1 0"/>
    <limit lower="-1.57" upper="1.57" effort="100" velocity="1"/>
  </joint>

  <!-- Left leg -->
  <link name="left_upper_leg">
    <visual>
      <geometry>
        <capsule length="0.3" radius="0.06"/>
      </geometry>
      <material name="purple">
        <color rgba="0.5 0.0 1.0 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <capsule length="0.3" radius="0.06"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="0.8"/>
      <inertia ixx="0.002" ixy="0.0" ixz="0.0" iyy="0.002" iyz="0.0" izz="0.002"/>
    </inertial>
  </link>

  <joint name="torso_to_left_upper_leg" type="revolute">
    <parent link="torso"/>
    <child link="left_upper_leg"/>
    <origin xyz="0.05 0 -0.2"/>
    <axis xyz="0 1 0"/>
    <limit lower="-1.57" upper="1.57" effort="100" velocity="1"/>
  </joint>

  <link name="left_lower_leg">
    <visual>
      <geometry>
        <capsule length="0.3" radius="0.05"/>
      </geometry>
      <material name="purple">
        <color rgba="0.5 0.0 1.0 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <capsule length="0.3" radius="0.05"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="0.6"/>
      <inertia ixx="0.002" ixy="0.0" ixz="0.0" iyy="0.002" iyz="0.0" izz="0.002"/>
    </inertial>
  </link>

  <joint name="left_upper_leg_to_lower_leg" type="revolute">
    <parent link="left_upper_leg"/>
    <child link="left_lower_leg"/>
    <origin xyz="0 0 -0.3"/>
    <axis xyz="0 1 0"/>
    <limit lower="-1.57" upper="1.57" effort="100" velocity="1"/>
  </joint>

  <!-- Right leg (mirror of left leg) -->
  <link name="right_upper_leg">
    <visual>
      <geometry>
        <capsule length="0.3" radius="0.06"/>
      </geometry>
      <material name="purple">
        <color rgba="0.5 0.0 1.0 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <capsule length="0.3" radius="0.06"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="0.8"/>
      <inertia ixx="0.002" ixy="0.0" ixz="0.0" iyy="0.002" iyz="0.0" izz="0.002"/>
    </inertial>
  </link>

  <joint name="torso_to_right_upper_leg" type="revolute">
    <parent link="torso"/>
    <child link="right_upper_leg"/>
    <origin xyz="-0.05 0 -0.2"/>
    <axis xyz="0 1 0"/>
    <limit lower="-1.57" upper="1.57" effort="100" velocity="1"/>
  </joint>

  <link name="right_lower_leg">
    <visual>
      <geometry>
        <capsule length="0.3" radius="0.05"/>
      </geometry>
      <material name="purple">
        <color rgba="0.5 0.0 1.0 1.0"/>
      </material>
    </visual>
    <collision>
      <geometry>
        <capsule length="0.3" radius="0.05"/>
      </geometry>
    </collision>
    <inertial>
      <mass value="0.6"/>
      <inertia ixx="0.002" ixy="0.0" ixz="0.0" iyy="0.002" iyz="0.0" izz="0.002"/>
    </inertial>
  </link>

  <joint name="right_upper_leg_to_lower_leg" type="revolute">
    <parent link="right_upper_leg"/>
    <child link="right_lower_leg"/>
    <origin xyz="0 0 -0.3"/>
    <axis xyz="0 1 0"/>
    <limit lower="-1.57" upper="1.57" effort="100" velocity="1"/>
  </joint>

</robot>
```

### Loading and Visualizing the URDF

To load and visualize your URDF model, you can use the `robot_state_publisher` and RViz2:

1. Create a launch file to load the URDF:
```python
# my_robot_tutorials/launch/urdf_display.launch.py
import os
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node
from ament_index_python.packages import get_package_share_directory

def generate_launch_description():
    # Find the URDF file
    urdf_dir = os.path.join(
        get_package_share_directory('my_robot_tutorials'),
        'urdf'
    )
    urdf_file = os.path.join(urdf_dir, 'basic_humanoid.urdf')
    
    with open(urdf_file, 'r') as infp:
        robot_desc = infp.read()

    return LaunchDescription([
        Node(
            package='robot_state_publisher',
            executable='robot_state_publisher',
            name='robot_state_publisher',
            output='screen',
            parameters=[{
                'robot_description': robot_desc,
                'use_sim_time': False
            }]
        ),
        Node(
            package='joint_state_publisher_gui',
            executable='joint_state_publisher_gui',
            name='joint_state_publisher_gui',
            output='screen'
        ),
        Node(
            package='rviz2',
            executable='rviz2',
            name='rviz2',
            output='screen'
        )
    ])
```

2. Run the visualization:
```bash
ros2 launch my_robot_tutorials urdf_display.launch.py
```

## Practice Exercises

### Exercise 1: Custom Messages and Services
1. Create a custom message to represent a humanoid robot's state
2. Create a service that accepts joint commands and returns execution status
3. Implement a node that uses these custom types

### Exercise 2: Advanced Robot Controller
1. Implement a controller that makes the robot wave with its arm
2. Use joint trajectory messages for smooth movement
3. Add safety checks to ensure joint limits are not exceeded

### Exercise 3: URDF Model Enhancement
1. Enhance the basic humanoid model with realistic dimensions
2. Add sensors (e.g., IMU, cameras) to the model
3. Create a launch file that visualizes the enhanced model

## Assignment: Complete Robot Node

Create a comprehensive ROS 2 node that:
1. Publishes joint state information for the humanoid model
2. Subscribes to commands to move the robot's joints
3. Uses a service to report robot status
4. Implements a custom message type
5. Includes a launch file to start the system
6. Publishes TF transforms for all links

Demonstrate your node controlling the humanoid model in RViz2.

## Integration with AI/ML (rclpy)

ROS 2 is particularly powerful when integrated with Python-based AI/ML frameworks. Here's an example of how to integrate a simple neural network with ROS 2:

```python
# my_robot_tutorials/my_robot_tutorials/ml_controller.py
import rclpy
from rclpy.node import Node
import numpy as np
from std_msgs.msg import Float64MultiArray
from sensor_msgs.msg import JointState

# Simple neural network class (for demonstration)
class SimpleNeuralNet:
    def __init__(self, input_size, output_size):
        self.weights = np.random.randn(output_size, input_size) * 0.5
        self.bias = np.zeros((output_size, 1))
    
    def predict(self, inputs):
        # Simple linear transformation with sigmoid activation
        z = np.dot(self.weights, inputs) + self.bias
        return self.sigmoid(z)
    
    def sigmoid(self, x):
        return 1 / (1 + np.exp(-np.clip(x, -250, 250)))

class MLController(Node):
    def __init__(self):
        super().__init__('ml_controller')
        
        # Create neural network (3 inputs: sensor data; 4 outputs: joint commands)
        self.nn = SimpleNeuralNet(input_size=3, output_size=4)
        
        # Subscriber for sensor data
        self.sensor_subscriber = self.create_subscription(
            Float64MultiArray,
            'sensor_data',
            self.sensor_callback,
            10
        )
        
        # Publisher for joint commands
        self.joint_publisher = self.create_publisher(
            Float64MultiArray,
            'joint_commands',
            10
        )
        
        self.get_logger().info('ML Controller initialized')
    
    def sensor_callback(self, msg):
        # Convert sensor data to numpy array
        sensor_data = np.array(msg.data).reshape(-1, 1)
        
        # Get neural network prediction
        joint_commands = self.nn.predict(sensor_data)
        
        # Publish joint commands
        cmd_msg = Float64MultiArray()
        cmd_msg.data = joint_commands.flatten().tolist()
        self.joint_publisher.publish(cmd_msg)
        
        self.get_logger().info(f'Published joint commands: {cmd_msg.data}')

def main(args=None):
    rclpy.init(args=args)
    ml_controller = MLController()
    rclpy.spin(ml_controller)
    ml_controller.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
```

## Debugging and Introspection Tools

ROS 2 provides several powerful tools for debugging and understanding your system:

1. **ros2 topic**: Monitor and interact with topics
```bash
ros2 topic list          # List all topics
ros2 topic info <topic>  # Get info about a topic
ros2 topic echo <topic>  # Print messages on a topic
ros2 topic pub <topic> <type> <values>  # Publish to a topic
```

2. **ros2 node**: Manage nodes
```bash
ros2 node list           # List all nodes
ros2 node info <node>    # Get info about a node
```

3. **ros2 service**: Work with services
```bash
ros2 service list        # List all services
ros2 service call <service> <type> <request>  # Call a service
```

4. **rqt_graph**: Visualize the node graph
```bash
rqt_graph
```

5. **ros2 bag**: Record and replay data
```bash
# Recording
ros2 bag record -a

# Playing back
ros2 bag play <bag_directory>
```

## Summary

In these weeks, you've delved deep into ROS 2 fundamentals, learning:
- How to create custom message and action types
- How to build sophisticated robot controllers with rclpy
- How to create and work with URDF models
- How to integrate AI/ML with ROS 2
- How to use debugging and introspection tools

These skills form the foundation for more advanced robotics applications in the next modules.

## Additional Resources

- [ROS 2 URDF Tutorials](https://docs.ros.org/en/humble/Tutorials/Intermediate/URDF/Building-A-Visual-Robot-Model-With-URDF-From-Scratch.html)
- [ROS 2 Actions Tutorial](https://docs.ros.org/en/humble/Tutorials/Intermediate/Writing-an-Action-Server-Client/Python.html)
- [Robotics with ROS 2 and Python](https://navigation.ros.org/tutorials/)