# Gazebo Environment Exercise

## Objective

In this exercise, you will create a custom Gazebo environment for humanoid robot testing, configure physics properties, and implement sensor simulation to understand the fundamentals of robotics simulation.

## Prerequisites

- Completed Week 1-2 of Module 1 (ROS 2 fundamentals)
- Completed Week 6-7 content of Module 2
- Gazebo Classic/11+ installed
- Basic understanding of URDF/SDF

## Tasks

### Task 1: Create a Custom Gazebo World

1. Create a directory for your worlds:
   ```bash
   mkdir -p ~/gazebo_worlds/physical_ai_worlds
   cd ~/gazebo_worlds/physical_ai_worlds
   ```

2. Create a custom world file (`humanoid_test.world`):
   ```xml
   <?xml version="1.0" ?>
   <sdf version="1.7">
     <world name="humanoid_test">
       <!-- Include the default world -->
       <include>
         <uri>model://ground_plane</uri>
       </include>

       <include>
         <uri>model://sun</uri>
       </include>

       <!-- Create a simple room environment -->
       <model name="room_walls">
         <pose>0 0 2.5 0 0 0</pose>
         <static>true</static>
         
         <!-- Wall segments -->
         <link name="wall1">
           <pose>-5 0 2.5 0 0 0</pose>
           <collision name="collision">
             <geometry>
               <box>
                 <size>0.1 10 5</size>
               </box>
             </geometry>
           </collision>
           <visual name="visual">
             <geometry>
               <box>
                 <size>0.1 10 5</size>
               </box>
             </geometry>
             <material>
               <ambient>0.8 0.8 0.8 1</ambient>
               <diffuse>0.8 0.8 0.8 1</diffuse>
             </material>
           </visual>
         </link>
         
         <link name="wall2">
           <pose>5 0 2.5 0 0 0</pose>
           <collision name="collision">
             <geometry>
               <box>
                 <size>0.1 10 5</size>
               </box>
             </geometry>
           </collision>
           <visual name="visual">
             <geometry>
               <box>
                 <size>0.1 10 5</size>
               </box>
             </geometry>
             <material>
               <ambient>0.8 0.8 0.8 1</ambient>
               <diffuse>0.8 0.8 0.8 1</diffuse>
             </material>
           </visual>
         </link>
         
         <link name="wall3">
           <pose>0 -5 2.5 0 0 1.570796</pose>
           <collision name="collision">
             <geometry>
               <box>
                 <size>0.1 10 5</size>
               </box>
             </geometry>
           </collision>
           <visual name="visual">
             <geometry>
               <box>
                 <size>0.1 10 5</size>
               </box>
             </geometry>
             <material>
               <ambient>0.8 0.8 0.8 1</ambient>
               <diffuse>0.8 0.8 0.8 1</diffuse>
             </material>
           </visual>
         </link>
         
         <link name="wall4">
           <pose>0 5 2.5 0 0 1.570796</pose>
           <collision name="collision">
             <geometry>
               <box>
                 <size>0.1 10 5</size>
               </box>
             </geometry>
           </collision>
           <visual name="visual">
             <geometry>
               <box>
                 <size>0.1 10 5</size>
               </box>
             </geometry>
             <material>
               <ambient>0.8 0.8 0.8 1</ambient>
               <diffuse>0.8 0.8 0.8 1</diffuse>
             </material>
           </visual>
         </link>
       </model>

       <!-- Add furniture items for humanoid testing -->
       <model name="table">
         <pose>2 0 0.5 0 0 0</pose>
         <link name="table_base">
           <collision name="collision">
             <geometry>
               <box>
                 <size>1.5 0.8 0.8</size>
               </box>
             </geometry>
           </collision>
           <visual name="visual">
             <geometry>
               <box>
                 <size>1.5 0.8 0.8</size>
               </box>
             </geometry>
             <material>
               <ambient>0.6 0.4 0.2 1</ambient>
               <diffuse>0.6 0.4 0.2 1</diffuse>
             </material>
           </visual>
         </link>
       </model>

       <model name="box">
         <pose>-2 1 0.2 0 0 0</pose>
         <link name="box_link">
           <collision name="collision">
             <geometry>
               <box>
                 <size>0.4 0.4 0.4</size>
               </box>
             </geometry>
           </collision>
           <visual name="visual">
             <geometry>
               <box>
                 <size>0.4 0.4 0.4</size>
               </box>
             </geometry>
             <material>
               <ambient>0.3 0.6 0.8 1</ambient>
               <diffuse>0.3 0.6 0.8 1</diffuse>
             </material>
           </visual>
         </link>
       </model>

       <!-- Physics properties -->
       <physics type="ode">
         <max_step_size>0.001</max_step_size>
         <real_time_factor>1</real_time_factor>
         <real_time_update_rate>1000</real_time_update_rate>
         <gravity>0 0 -9.8</gravity>
       </physics>
     </world>
   </sdf>
   ```

### Task 2: Create a Humanoid Robot Model for Gazebo

1. Create a directory for your robot model:
   ```bash
   mkdir -p ~/.gazebo/models/humanoid_simple
   ```

2. Create the model.config file (`~/.gazebo/models/humanoid_simple/model.config`):
   ```xml
   <?xml version="1.0"?>
   <model>
     <name>humanoid_simple</name>
     <version>1.0</version>
     <sdf version="1.5">model.sdf</sdf>
     <author>
       <name>Your Name</name>
       <email>your.email@example.com</email>
     </author>
     <description>A simple humanoid robot for testing.</description>
   </model>
   ```

3. Create the model SDF file (`~/.gazebo/models/humanoid_simple/model.sdf`):
   ```xml
   <?xml version="1.0" ?>
   <sdf version="1.5">
     <model name="humanoid_simple">
       <!-- Torso -->
       <link name="torso">
         <pose>0 0 1 0 0 0</pose>
         <inertial>
           <mass>10</mass>
           <inertia>
             <ixx>0.1</ixx>
             <ixy>0</ixy>
             <ixz>0</ixz>
             <iyy>0.1</iyy>
             <iyz>0</iyz>
             <izz>0.1</izz>
           </inertia>
         </inertial>
         <visual name="visual">
           <geometry>
             <box>
               <size>0.3 0.3 0.5</size>
             </box>
           </geometry>
         </visual>
         <collision name="collision">
           <geometry>
             <box>
               <size>0.3 0.3 0.5</size>
             </box>
           </geometry>
         </collision>
       </link>

       <!-- Head -->
       <link name="head">
         <pose>0 0 0.35 0 0 0</pose>
         <inertial>
           <mass>2</mass>
           <inertia>
             <ixx>0.01</ixx>
             <ixy>0</ixy>
             <ixz>0</ixz>
             <iyy>0.01</iyy>
             <iyz>0</iyz>
             <izz>0.01</izz>
           </inertia>
         </inertial>
         <visual name="visual">
           <geometry>
             <sphere>
               <radius>0.15</radius>
             </sphere>
           </geometry>
         </visual>
         <collision name="collision">
           <geometry>
             <sphere>
               <radius>0.15</radius>
             </sphere>
           </geometry>
         </collision>
       </link>

       <!-- Joint connecting head to torso -->
       <joint name="neck_joint" type="revolute">
         <parent>torso</parent>
         <child>head</child>
         <axis>
           <xyz>0 1 0</xyz>
           <limit>
             <lower>-0.5</lower>
             <upper>0.5</upper>
           </limit>
         </axis>
       </joint>

       <!-- Left leg -->
       <link name="left_upper_leg">
         <pose>-0.1 0 -0.25 0 0 0</pose>
         <inertial>
           <mass>3</mass>
           <inertia>
             <ixx>0.01</ixx>
             <ixy>0</ixy>
             <ixz>0</ixz>
             <iyy>0.01</iyy>
             <iyz>0</iyz>
             <izz>0.01</izz>
           </inertia>
         </inertial>
         <visual name="visual">
           <geometry>
             <cylinder>
               <radius>0.08</radius>
               <length>0.4</length>
             </cylinder>
           </geometry>
         </visual>
         <collision name="collision">
           <geometry>
             <cylinder>
               <radius>0.08</radius>
               <length>0.4</length>
             </cylinder>
           </geometry>
         </collision>
       </link>

       <link name="left_lower_leg">
         <pose>-0.1 0 -0.65 0 0 0</pose>
         <inertial>
           <mass>2</mass>
           <inertia>
             <ixx>0.01</ixx>
             <ixy>0</ixy>
             <ixz>0</ixz>
             <iyy>0.01</iyy>
             <iyz>0</iyz>
             <izz>0.01</izz>
           </inertia>
         </inertial>
         <visual name="visual">
           <geometry>
             <cylinder>
               <radius>0.07</radius>
               <length>0.4</length>
             </cylinder>
           </geometry>
         </visual>
         <collision name="collision">
           <geometry>
             <cylinder>
               <radius>0.07</radius>
               <length>0.4</length>
             </cylinder>
           </geometry>
         </collision>
       </link>

       <joint name="left_hip_joint" type="revolute">
         <parent>torso</parent>
         <child>left_upper_leg</child>
         <axis>
           <xyz>0 1 0</xyz>
           <limit>
             <lower>-1.57</lower>
             <upper>1.57</upper>
           </limit>
         </axis>
       </joint>

       <joint name="left_knee_joint" type="revolute">
         <parent>left_upper_leg</parent>
         <child>left_lower_leg</child>
         <axis>
           <xyz>0 1 0</xyz>
           <limit>
             <lower>0</lower>
             <upper>1.57</upper>
           </limit>
         </axis>
       </joint>

       <!-- Right leg -->
       <link name="right_upper_leg">
         <pose>0.1 0 -0.25 0 0 0</pose>
         <inertial>
           <mass>3</mass>
           <inertia>
             <ixx>0.01</ixx>
             <ixy>0</ixy>
             <ixz>0</ixz>
             <iyy>0.01</iyy>
             <iyz>0</iyz>
             <izz>0.01</izz>
           </inertia>
         </inertial>
         <visual name="visual">
           <geometry>
             <cylinder>
               <radius>0.08</radius>
               <length>0.4</length>
             </cylinder>
           </geometry>
         </visual>
         <collision name="collision">
           <geometry>
             <cylinder>
               <radius>0.08</radius>
               <length>0.4</length>
             </cylinder>
           </geometry>
         </collision>
       </link>

       <link name="right_lower_leg">
         <pose>0.1 0 -0.65 0 0 0</pose>
         <inertial>
           <mass>2</mass>
           <inertia>
             <ixx>0.01</ixx>
             <ixy>0</ixy>
             <ixz>0</ixz>
             <iyy>0.01</iyy>
             <iyz>0</iyz>
             <izz>0.01</izz>
           </inertia>
         </inertial>
         <visual name="visual">
           <geometry>
             <cylinder>
               <radius>0.07</radius>
               <length>0.4</length>
             </cylinder>
           </geometry>
         </visual>
         <collision name="collision">
           <geometry>
             <cylinder>
               <radius>0.07</radius>
               <length>0.4</length>
             </cylinder>
           </geometry>
         </collision>
       </link>

       <joint name="right_hip_joint" type="revolute">
         <parent>torso</parent>
         <child>right_upper_leg</child>
         <axis>
           <xyz>0 1 0</xyz>
           <limit>
             <lower>-1.57</lower>
             <upper>1.57</upper>
           </limit>
         </axis>
       </joint>

       <joint name="right_knee_joint" type="revolute">
         <parent>right_upper_leg</parent>
         <child>right_lower_leg</child>
         <axis>
           <xyz>0 1 0</xyz>
           <limit>
             <lower>0</lower>
             <upper>1.57</upper>
           </limit>
         </axis>
       </joint>

       <!-- Plugins for ROS control -->
       <plugin name="gazebo_ros_control" filename="libgazebo_ros_control.so">
         <robotNamespace>/humanoid_simple</robotNamespace>
       </plugin>
     </model>
   </sdf>
   ```

### Task 3: Test Your Environment

1. Launch Gazebo with your custom world:
   ```bash
   gazebo --verbose ~/gazebo_worlds/physical_ai_worlds/humanoid_test.world
   ```

2. In Gazebo, insert your humanoid robot model into the environment.

3. Test physics by observing how the robot interacts with the environment.

### Task 4: Add Sensors to Your Robot

1. Modify the humanoid model to include sensors by adding a LiDAR to the head:
   ```xml
   <!-- Add this inside the head link -->
   <sensor name="lidar" type="ray">
     <pose>0.1 0 0 0 0 0</pose>
     <ray>
       <scan>
         <horizontal>
           <samples>360</samples>
           <resolution>1</resolution>
           <min_angle>-3.14159</min_angle>
           <max_angle>3.14159</max_angle>
         </horizontal>
       </scan>
       <range>
         <min>0.1</min>
         <max>10</max>
         <resolution>0.01</resolution>
       </range>
     </ray>
     <plugin name="lidar_controller" filename="libgazebo_ros_ray_sensor.so">
       <ros>
         <namespace>/humanoid_simple</namespace>
         <remapping>~/out:=scan</remapping>
       </ros>
       <output_type>sensor_msgs/LaserScan</output_type>
     </plugin>
   </sensor>
   ```

### Task 5: Create a Launch File for the Simulation

1. Create a launch directory in your ROS 2 package:
   ```bash
   mkdir -p ~/ros2_ws/src/robot_nodes_exercises/launch
   ```

2. Create a launch file (`~/ros2_ws/src/robot_nodes_exercises/launch/gazebo_simulation.launch.py`):
   ```python
   import os
   from launch import LaunchDescription
   from launch.actions import ExecuteProcess
   from launch.actions import IncludeLaunchDescription
   from launch.launch_description_sources import PythonLaunchDescriptionSource
   from launch.substitutions import PathJoinSubstitution
   from launch_ros.actions import Node
   from launch_ros.substitutions import FindPackageShare


   def generate_launch_description():
       # Path to the world file
       world_file = PathJoinSubstitution([
           FindPackageShare('robot_nodes_exercises'),
           'worlds',
           'humanoid_test.world'
       ])
       
       # Launch Gazebo with our world
       gazebo_server = ExecuteProcess(
           cmd=['gzserver', '-s', 'libgazebo_ros_init.so', '-s', 'libgazebo_ros_factory.so', world_file],
           output='screen'
       )
       
       gazebo_client = ExecuteProcess(
           cmd=['gzclient'],
           output='screen'
       )
       
       # Spawn the robot in Gazebo
       spawn_entity = Node(
           package='gazebo_ros',
           executable='spawn_entity.py',
           arguments=[
               '-entity', 'humanoid_simple',
               '-x', '0', '-y', '0', '-z', '1.0',
               '-topic', 'robot_description'
           ],
           output='screen'
       )
       
       # Robot State Publisher
       robot_state_publisher = Node(
           package='robot_state_publisher',
           executable='robot_state_publisher',
           parameters=[{'use_sim_time': True}]
       )
       
       return LaunchDescription([
           gazebo_server,
           gazebo_client,
           robot_state_publisher,
           spawn_entity
       ])
   ```

3. Create a directory for world files and copy your world file:
   ```bash
   mkdir -p ~/ros2_ws/src/robot_nodes_exercises/worlds
   cp ~/gazebo_worlds/physical_ai_worlds/humanoid_test.world ~/ros2_ws/src/robot_nodes_exercises/worlds/
   ```

## Assessment

Complete the following to verify your understanding:

1. Extend your humanoid model to include a simple arm with 2 joints
2. Add a camera sensor to your robot model
3. Modify your world to include more complex obstacles and scenarios
4. Implement a simple ROS 2 node that reads data from your robot's sensors
5. Document the differences between your simulation and real-world robot behavior

## Resources

- [Gazebo Tutorials](http://gazebosim.org/tutorials)
- [SDF File Format](http://sdformat.org/spec)
- [ROS with Gazebo](https://classic.gazebosim.org/tutorials?tut=ros2_overview)