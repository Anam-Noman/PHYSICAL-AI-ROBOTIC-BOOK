---
title: Week 6-7 - Gazebo Simulation Fundamentals
sidebar_position: 2
---

# Week 6-7: Gazebo Simulation Fundamentals

## Learning Objectives

By the end of these weeks, you will:

- Understand Gazebo's architecture and physics engine capabilities
- Create realistic simulation environments with accurate physics parameters
- Model various robot sensors (LiDAR, cameras, IMU) in simulation
- Connect Gazebo to ROS 2 using plugins and interfaces
- Validate simulation against real-world physics
- Set up a complete simulation pipeline for humanoid robots

## Introduction to Gazebo

Gazebo is a robotics simulator that provides realistic sensor simulation and physics-based interactions. It's widely used in robotics research and development to test algorithms and robot behaviors without requiring physical hardware.

### Key Features of Gazebo

1. **Physics Simulation**: Accurate simulation of rigid body dynamics, collisions, and contacts
2. **Sensor Simulation**: Realistic simulation of cameras, LiDAR, IMUs, and other sensors
3. **Environment Modeling**: Tools to create and customize 3D worlds with various objects
4. **ROS Integration**: Seamless integration with ROS/ROS 2 via plugins
5. **Multi-robot Support**: Ability to simulate multiple robots in the same environment
6. **Programmable Objects**: Support for simulation of dynamic objects and actors

### Gazebo Architecture

Gazebo consists of several key components:

- **Server (gzserver)**: Handles the physics simulation and sensor processing
- **Client (gzclient)**: Provides the visual interface for visualization
- **Gazebo Transport**: Message passing system for communication between components
- **Plugins**: Extendable functionality for connecting to ROS, controlling objects, etc.

## Setting up Your Gazebo Environment

### Installing Gazebo Harmonic

First, ensure Gazebo is properly installed:

```bash
# Update package list
sudo apt update

# Install Gazebo Harmonic
sudo apt install gz-harmonic

# Verify installation
gz --version
```

### Testing Gazebo Installation

Run a basic Gazebo simulation to ensure everything works:

```bash
gz sim
```

This should open the Gazebo GUI with a default world.

### Gazebo-ROS Integration

To integrate Gazebo with ROS 2, install the required packages:

```bash
sudo apt install ros-humble-gazebo-ros-pkgs ros-humble-gazebo-ros2-control
```

## Creating Gazebo Worlds

A Gazebo world is defined by an SDF (Simulation Description Format) file. This XML-based format describes the environment, physics parameters, and objects in the simulation.

### Basic World Structure

Let's create a simple Gazebo world for humanoid robot testing:

```xml
<!-- unity-assets/environments/basic_humanoid_lab.world -->
<?xml version="1.0" ?>
<sdf version="1.7">
  <world name="basic_humanoid_lab">
    <!-- Physics Engine Configuration -->
    <physics type="ode">
      <gravity>0 0 -9.8</gravity>
      <max_step_size>0.001</max_step_size>
      <real_time_factor>1.0</real_time_factor>
      <real_time_update_rate>1000</real_time_update_rate>
      <ode>
        <solver>
          <type>quick</type>
          <iters>10</iters>
          <sor>1.3</sor>
        </solver>
        <constraints>
          <cfm>0.0</cfm>
          <erp>0.2</erp>
          <contact_max_correcting_vel>100.0</contact_max_correcting_vel>
          <contact_surface_layer>0.001</contact_surface_layer>
        </constraints>
      </ode>
    </physics>

    <!-- Lighting -->
    <light name="sun" type="directional">
      <cast_shadows>true</cast_shadows>
      <pose>0 0 10 0 0 0</pose>
      <diffuse>0.8 0.8 0.8 1</diffuse>
      <specular>0.2 0.2 0.2 1</specular>
      <attenuation>
        <range>1000</range>
        <constant>0.9</constant>
        <linear>0.01</linear>
        <quadratic>0.001</quadratic>
      </attenuation>
      <direction>-0.2 -0.4 -0.9</direction>
    </light>

    <!-- Ground Plane -->
    <model name="ground_plane">
      <static>true</static>
      <link name="link">
        <collision name="collision">
          <geometry>
            <plane>
              <normal>0 0 1</normal>
              <size>100 100</size>
            </plane>
          </geometry>
          <surface>
            <friction>
              <ode>
                <mu>1.0</mu>
                <mu2>1.0</mu2>
              </ode>
              <torsional>
                <coefficient>1.0</coefficient>
                <use_patch_radius>false</use_patch_radius>
                <surface_radius>0.01</surface_radius>
              </torsional>
            </friction>
            <contact>
              <ode>
                <kp>1e+16</kp>
                <kd>1e+13</kd>
                <max_vel>100.0</max_vel>
                <min_depth>0.001</min_depth>
              </ode>
            </contact>
          </surface>
        </collision>
        <visual name="visual">
          <cast_shadows>false</cast_shadows>
          <geometry>
            <plane>
              <normal>0 0 1</normal>
              <size>10 10</size>
            </plane>
          </geometry>
          <material>
            <ambient>0.7 0.7 0.7 1.0</ambient>
            <diffuse>0.7 0.7 0.7 1.0</diffuse>
            <specular>0.7 0.7 0.7 1.0</specular>
          </material>
        </visual>
      </link>
    </model>

    <!-- Example objects -->
    <model name="table">
      <pose>2 0 0.5 0 0 0</pose>
      <link name="table_link">
        <collision name="collision">
          <geometry>
            <box>
              <size>1 0.5 0.8</size>
            </box>
          </geometry>
        </collision>
        <visual name="visual">
          <geometry>
            <box>
              <size>1 0.5 0.8</size>
            </box>
          </geometry>
          <material>
            <ambient>0.8 0.6 0.4 1.0</ambient>
            <diffuse>0.8 0.6 0.4 1.0</diffuse>
            <specular>0.8 0.6 0.4 1.0</specular>
          </material>
        </visual>
        <inertial>
          <mass>10.0</mass>
          <inertia>
            <ixx>1.0</ixx>
            <ixy>0.0</ixy>
            <ixz>0.0</ixz>
            <iyy>1.0</iyy>
            <iyz>0.0</iyz>
            <izz>1.0</izz>
          </inertia>
        </inertial>
      </link>
    </model>

    <!-- Include a robot model (to be loaded separately) -->
    <include>
      <uri>model://humanoid_robot</uri>
      <pose>0 0 1.0 0 0 0</pose>
    </include>
  </world>
</sdf>
```

## Modeling Robot Sensors in Gazebo

Gazebo can simulate various types of sensors that match real hardware. Here's how to add common robot sensors to your robot model:

### Adding a Camera Sensor

```xml
<!-- Example: Adding a camera to a robot link -->
<link name="camera_link">
  <pose>0.1 0 0 0 0 0</pose>
  <visual name="camera_visual">
    <geometry>
      <cylinder>
        <radius>0.02</radius>
        <length>0.05</length>
      </cylinder>
    </geometry>
  </visual>
  <collision name="camera_collision">
    <geometry>
      <cylinder>
        <radius>0.02</radius>
        <length>0.05</length>
      </cylinder>
    </geometry>
  </collision>
  <sensor name="camera" type="camera">
    <camera>
      <horizontal_fov>1.047</horizontal_fov> <!-- 60 degrees -->
      <image>
        <width>640</width>
        <height>480</height>
        <format>R8G8B8</format>
      </image>
      <clip>
        <near>0.1</near>
        <far>10</far>
      </clip>
    </camera>
    <always_on>1</always_on>
    <update_rate>30</update_rate>
    <visualize>true</visualize>
  </sensor>
</link>
```

### Adding a LiDAR Sensor

```xml
<!-- Example: Adding a LiDAR to a robot link -->
<link name="lidar_link">
  <pose>0.15 0 0.1 0 0 0</pose>
  <visual name="lidar_visual">
    <geometry>
      <cylinder>
        <radius>0.05</radius>
        <length>0.05</length>
      </cylinder>
    </geometry>
  </visual>
  <collision name="lidar_collision">
    <geometry>
      <cylinder>
        <radius>0.05</radius>
        <length>0.05</length>
      </cylinder>
    </geometry>
  </collision>
  <sensor name="lidar" type="ray">
    <ray>
      <scan>
        <horizontal>
          <samples>720</samples>
          <resolution>1</resolution>
          <min_angle>-1.570796</min_angle> <!-- -90 degrees -->
          <max_angle>1.570796</max_angle>   <!-- 90 degrees -->
        </horizontal>
      </scan>
      <range>
        <min>0.1</min>
        <max>10.0</max>
        <resolution>0.01</resolution>
      </range>
    </ray>
    <always_on>1</always_on>
    <update_rate>10</update_rate>
    <visualize>true</visualize>
  </sensor>
</link>
```

### Adding an IMU Sensor

```xml
<!-- Example: Adding an IMU to a robot link -->
<link name="imu_link">
  <pose>0 0 0.05 0 0 0</pose>
  <sensor name="imu_sensor" type="imu">
    <always_on>1</always_on>
    <update_rate>100</update_rate>
    <imu>
      <angular_velocity>
        <x>
          <noise type="gaussian">
            <mean>0.0</mean>
            <stddev>0.0017</stddev>
          </noise>
        </x>
        <y>
          <noise type="gaussian">
            <mean>0.0</mean>
            <stddev>0.0017</stddev>
          </noise>
        </y>
        <z>
          <noise type="gaussian">
            <mean>0.0</mean>
            <stddev>0.0017</stddev>
          </noise>
        </z>
      </angular_velocity>
      <linear_acceleration>
        <x>
          <noise type="gaussian">
            <mean>0.0</mean>
            <stddev>1.7e-2</stddev>
          </noise>
        </x>
        <y>
          <noise type="gaussian">
            <mean>0.0</mean>
            <stddev>1.7e-2</stddev>
          </noise>
        </y>
        <z>
          <noise type="gaussian">
            <mean>0.0</mean>
            <stddev>1.7e-2</stddev>
          </noise>
        </z>
      </linear_acceleration>
    </imu>
  </sensor>
</link>
```

## Gazebo-ROS Integration

To connect Gazebo with ROS 2, you'll use Gazebo plugins. Here are key plugins for humanoid robot simulation:

### ROS Control Interface

Create a configuration file for ROS control interface:

```xml
<!-- Example: Control interface for a humanoid robot -->
<gazebo>
  <plugin filename="libgazebo_ros2_control.so" name="gazebo_ros2_control">
    <parameters>$(find-pkg-share my_robot_hardware)/config/my_robot_controllers.yaml</parameters>
  </plugin>
</gazebo>
```

### ROS Sensors Interface

Sensors in Gazebo automatically interface with ROS when properly configured in the URDF:

```xml
<!-- Example: Camera in URDF with ROS interface -->
<gazebo reference="camera_link">
  <sensor type="camera" name="camera1">
    <update_rate>30</update_rate>
    <camera name="head">
      <horizontal_fov>1.3962634</horizontal_fov>
      <image>
        <width>800</width>
        <height>800</height>
        <format>R8G8B8</format>
      </image>
      <clip>
        <near>0.02</near>
        <far>300</far>
      </clip>
    </camera>
    <plugin name="camera_controller" filename="libgazebo_ros_camera.so">
      <frame_name>camera_link</frame_name>
      <update_rate>30</update_rate>
    </plugin>
  </sensor>
</gazebo>
```

## Running Gazebo with ROS Integration

### Launching a Simple Simulation

Create a launch file to start Gazebo with your robot model:

```python
# ros-workspaces/module_2_simulation_ws/launch/gazebo_simulation.launch.py
import os
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, ExecuteProcess, IncludeLaunchDescription
from launch.conditions import IfCondition
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch.substitutions import LaunchConfiguration, ThisLaunchFileDir
from launch_ros.actions import Node
from ament_index_python.packages import get_package_share_directory

def generate_launch_description():
    # Launch configuration
    use_sim_time = LaunchConfiguration('use_sim_time', default='true')
    world_name = LaunchConfiguration('world', default='basic_humanoid_lab.world')

    # World path
    world_path = os.path.join(
        get_package_share_directory('digital_twin_examples'),
        'worlds',
        world_name
    )

    # Launch Gazebo
    gazebo = ExecuteProcess(
        cmd=['gz', 'sim', '-r', world_path],
        output='screen'
    )

    return LaunchDescription([
        DeclareLaunchArgument(
            'use_sim_time',
            default_value='true',
            description='Use simulation (Gazebo) clock if true'
        ),
        DeclareLaunchArgument(
            'world',
            default_value='basic_humanoid_lab.world',
            description='Choose one of the world files from `/digital_twin_examples/worlds`'
        ),
        gazebo,
    ])
```

### Loading Robot Model in Gazebo

To load your robot model into Gazebo, you can spawn it using ROS services:

```python
# Example: Python script to spawn a robot model in Gazebo
import rclpy
from rclpy.node import Node
from std_srvs.srv import Empty
from geometry_msgs.msg import Pose
from gazebo_msgs.srv import SpawnEntity

class RobotSpawner(Node):
    def __init__(self):
        super().__init__('robot_spawner')
        
        # Create a client to spawn entities in Gazebo
        self.spawn_cli = self.create_client(SpawnEntity, '/spawn_entity')
        
        # Wait for the service to become available
        while not self.spawn_cli.wait_for_service(timeout_sec=1.0):
            self.get_logger().info('Service /spawn_entity not available, waiting again...')
        
        # Load the robot model SDF
        with open('/path/to/robot/model.sdf', 'r') as model_file:
            model_xml = model_file.read()
        
        # Create the request
        spawn_request = SpawnEntity.Request()
        spawn_request.name = "humanoid_robot"
        spawn_request.xml = model_xml
        spawn_request.initial_pose = Pose()
        spawn_request.initial_pose.position.x = 0.0
        spawn_request.initial_pose.position.y = 0.0
        spawn_request.initial_pose.position.z = 1.0
        
        # Call the service
        self.future = self.spawn_cli.call_async(spawn_request)
        self.get_logger().info('Sent request to spawn robot')

def main(args=None):
    rclpy.init(args=args)
    robot_spawner = RobotSpawner()
    
    # Spin until the service call is complete
    while rclpy.ok():
        rclpy.spin_once(robot_spawner)
        if robot_spawner.future.done():
            try:
                response = robot_spawner.future.result()
                robot_spawner.get_logger().info(f'Response: {response}')
            except Exception as e:
                robot_spawner.get_logger().error(f'Service call failed: {e}')
            break
    
    robot_spawner.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
```

## Physics Validation and Tuning

Validating simulation physics against real-world behavior is crucial for accurate digital twins.

### Gravity Compensation

Ensure simulation gravity matches real-world conditions:

```xml
<world name="validation_world">
  <physics type="ode">
    <gravity>0 0 -9.80665</gravity>  <!-- Precise Earth gravity -->
    <!-- ... -->
  </physics>
  <!-- ... -->
</world>
```

### Motor and Actuator Validation

Model motor characteristics accurately:

```xml
<joint name="motor_joint" type="revolute">
  <parent>link1</parent>
  <child>link2</child>
  <axis>
    <xyz>0 0 1</xyz>
    <limit>
      <lower>-1.57</lower>
      <upper>1.57</upper>
      <effort>100</effort>  <!-- Maximum torque in N*m -->
      <velocity>3.14</velocity>  <!-- Maximum velocity in rad/s -->
    </limit>
    <dynamics>
      <damping>0.1</damping>  <!-- Motor damping -->
      <friction>0.1</friction>  <!-- Static friction -->
    </dynamics>
  </axis>
</joint>
```

## Practice Exercises

### Exercise 1: Environment Creation
1. Create a Gazebo world that represents a humanoid robot testing lab
2. Include obstacles of various shapes and sizes
3. Set appropriate physics properties for realistic simulation
4. Add lighting to match typical indoor conditions

### Exercise 2: Sensor Integration
1. Add at least 3 different types of sensors to your humanoid robot model
2. Configure each sensor with realistic parameters
3. Verify that sensor data is published to appropriate ROS topics
4. Validate that sensor data resembles real hardware output

### Exercise 3: Physics Validation
1. Create a simple falling object experiment
2. Measure the simulated acceleration due to gravity
3. Compare simulation results with expected real-world values
4. Document any discrepancies and potential causes

## Simulation Performance Optimization

### Resource Management
- Control real-time factor to balance accuracy and performance
- Limit model complexity where appropriate
- Use appropriate update rates for different sensors

### Level of Detail (LOD)
Use simpler models when the robot is far from sensors:

```xml
<link name="complex_model_link">
  <visual name="detailed_visual">
    <geometry>
      <mesh filename="package://my_robot/meshes/detailed_model.dae"/>
    </geometry>
    <material>
      <script>Gazebo/Blue</script>
    </material>
  </visual>
  <collision name="simple_collision">
    <geometry>
      <cylinder>
        <radius>0.1</radius>
        <length>0.3</length>
      </cylinder>
    </geometry>
  </collision>
</link>
```

## Debugging Simulation Issues

Common issues and solutions:

1. **Robot falls through the ground**: Check collision geometries and physics parameters
2. **Joints behave unrealistically**: Verify joint limits, dynamics, and inertial properties
3. **Sensors don't publish data**: Ensure plugins are properly configured and loaded
4. **Simulation runs too slowly**: Reduce model complexity or adjust physics parameters

## Assignment: Complete Simulation Environment

Create a complete simulation environment for a humanoid robot that includes:
1. A realistic indoor environment with obstacles
2. A humanoid robot model with properly configured sensors
3. Appropriate physics parameters for realistic behavior
4. A launch file to start the complete simulation
5. Documentation validating the simulation's accuracy

## Summary

In these weeks, you've learned to:

- Create realistic simulation environments in Gazebo
- Model robot sensors with accurate physical properties
- Integrate Gazebo with ROS 2 using plugins
- Validate simulation physics against real-world behavior
- Optimize simulation performance

These skills form the foundation for creating accurate digital twins that can be used for development and testing before deploying to real hardware.

## Additional Resources

- [Gazebo Classic Documentation](http://gazebosim.org/)
- [ROS 2 with Gazebo Tutorials](https://classic.gazebosim.org/tutorials?cat=connect_ros)
- [Physics Validation Techniques](https://arxiv.org/abs/2008.09527)