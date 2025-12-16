# Path Planning Exercise

## Objective

In this exercise, you will implement path planning algorithms using the Nav2 framework for humanoid robots, configure the planner for bipedal locomotion, and test navigation in simulation environments.

## Prerequisites

- Completed Modules 1 and 2
- ROS 2 Humble Hawksbill installed
- Nav2 packages installed
- Gazebo simulation knowledge

## Tasks

### Task 1: Set Up Nav2 for Humanoid Robots

1. Verify Nav2 installation:
   ```bash
   # Check if Nav2 packages are installed
   apt list --installed | grep nav2
   ```

2. Create a new ROS 2 package for navigation exercises:
   ```bash
   cd ~/ros2_ws/src
   ros2 pkg create --build-type ament_python navigation_exercises
   cd navigation_exercises
   ```

3. Create the necessary directory structure:
   ```bash
   mkdir -p navigation_exercises/launch
   mkdir -p navigation_exercises/config
   mkdir -p navigation_exercises/maps
   ```

### Task 2: Create a Basic Map Server Node

1. Create a map server node (`map_server_node.py`) to provide a simple map:
   ```python
   import rclpy
   from rclpy.node import Node
   from nav_msgs.msg import OccupancyGrid
   from std_msgs.msg import Header
   from geometry_msgs.msg import Pose
   import numpy as np
   import time


   class SimpleMapServer(Node):

       def __init__(self):
           super().__init__('simple_map_server')
           
           # Publisher for the map
           self.map_publisher = self.create_publisher(OccupancyGrid, '/map', 1)
           
           # Create a timer to publish the map periodically
           self.timer = self.create_timer(5.0, self.publish_map)
           
           # Create a simple occupancy grid map (20x20 meters at 0.1m resolution)
           self.map_data = self.create_simple_map()
           
           self.get_logger().info('Simple Map Server node started')

       def create_simple_map(self):
           # Create a 200x200 grid (20x20 meters at 0.1m resolution)
           width = 200
           height = 200
           map_data = np.zeros((height, width), dtype=np.int8)
           
           # Add some obstacles
           # Left wall
           map_data[:, 0:5] = 100
           # Right wall
           map_data[:, width-5:width] = 100
           # Top wall
           map_data[0:5, :] = 100
           # Bottom wall
           map_data[height-5:height, :] = 100
           
           # Add internal obstacles
           map_data[50:60, 50:150] = 100  # Horizontal wall
           map_data[100:150, 80:90] = 100  # Vertical wall
           map_data[150:160, 120:180] = 100  # Another horizontal wall
           
           # Create narrow passages
           map_data[48:52, 75:76] = 0   # Narrow passage in horizontal wall
           map_data[98:102, 78:79] = 0  # Narrow passage in vertical wall
           
           return map_data.flatten()

       def publish_map(self):
           # Create the OccupancyGrid message
           msg = OccupancyGrid()
           
           # Header
           msg.header = Header()
           msg.header.stamp = self.get_clock().now().to_msg()
           msg.header.frame_id = 'map'
           
           # Metadata
           msg.info.map_load_time = self.get_clock().now().to_msg()
           msg.info.resolution = 0.1  # 0.1m per cell
           msg.info.width = 200       # 200 cells = 20m
           msg.info.height = 200      # 200 cells = 20m
           # Origin at bottom-left
           msg.info.origin = Pose()
           msg.info.origin.position.x = -10.0  # Center the map at (0,0)
           msg.info.origin.position.y = -10.0
           msg.info.origin.position.z = 0.0
           
           # Actual map data (flattened 2D array)
           msg.data = self.map_data
           
           self.map_publisher.publish(msg)
           self.get_logger().info('Published map with 200x200 cells')


   def main(args=None):
       rclpy.init(args=args)
       map_server = SimpleMapServer()
       rclpy.spin(map_server)
       map_server.destroy_node()
       rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

### Task 3: Create a Navigation Goal Publisher

1. Create a goal publisher node (`goal_publisher.py`) to send navigation goals:
   ```python
   import rclpy
   from rclpy.node import Node
   from geometry_msgs.msg import PoseStamped
   from nav2_msgs.action import NavigateToPose
   from rclpy.action import ActionClient
   import time
   import random


   class GoalPublisher(Node):

       def __init__(self):
           super().__init__('goal_publisher')
           
           # Action client for navigation
           self.nav_action_client = ActionClient(
               self, NavigateToPose, 'navigate_to_pose')
           
           # Timer to periodically send goals
           self.timer = self.create_timer(10.0, self.send_goal)
           
           # Goal positions (x, y) in the map frame
           self.goal_positions = [
               (5.0, 5.0),
               (-5.0, 5.0),
               (-5.0, -5.0),
               (5.0, -5.0),
               (0.0, 0.0)
           ]
           
           self.current_goal_index = 0
           
           self.get_logger().info('Goal Publisher node started')

       def send_goal(self):
           # Wait for the action server to be available
           self.nav_action_client.wait_for_server()
           
           # Create a navigation goal
           goal_msg = NavigateToPose.Goal()
           goal_msg.pose.header.frame_id = 'map'
           goal_msg.pose.header.stamp = self.get_clock().now().to_msg()
           
           # Select the next goal position
           goal_x, goal_y = self.goal_positions[self.current_goal_index % len(self.goal_positions)]
           self.current_goal_index += 1
           
           # Set the goal position (keeping orientation as default - facing forward)
           goal_msg.pose.pose.position.x = goal_x
           goal_msg.pose.pose.position.y = goal_y
           goal_msg.pose.pose.orientation.w = 1.0
           
           # Send the goal
           self.get_logger().info(f'Sending navigation goal to ({goal_x}, {goal_y})')
           
           future = self.nav_action_client.send_goal_async(
               goal_msg,
               feedback_callback=self.feedback_callback)
           
           future.add_done_callback(self.goal_response_callback)

       def goal_response_callback(self, future):
           goal_handle = future.result()
           if not goal_handle.accepted:
               self.get_logger().info('Goal rejected')
               return

           self.get_logger().info('Goal accepted')
           
           # Wait for result
           get_result_future = goal_handle.get_result_async()
           get_result_future.add_done_callback(self.get_result_callback)

       def get_result_callback(self, future):
           result = future.result().result
           self.get_logger().info(f'Navigation result: {result}')

       def feedback_callback(self, feedback_msg):
           feedback = feedback_msg.feedback
           self.get_logger().info(f'Navigation feedback: {feedback}')


   def main(args=None):
       rclpy.init(args=args)
       goal_publisher = GoalPublisher()
       rclpy.spin(goal_publisher)
       goal_publisher.destroy_node()
       rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

### Task 4: Create a Humanoid-Specific Navigation Planner Configuration

1. Create a Nav2 configuration file (`config/humanoid_nav2_params.yaml`) for humanoid-specific navigation:
   ```yaml
   amcl:
     ros__parameters:
       use_sim_time: True
       alpha1: 0.2
       alpha2: 0.2
       alpha3: 0.2
       alpha4: 0.2
       alpha5: 0.2
       base_frame_id: "base_footprint"
       beam_skip_distance: 0.5
       beam_skip_error_threshold: 0.9
       beam_skip_threshold: 0.3
       do_beamskip: false
       global_frame_id: "map"
       lambda_short: 0.1
       likelihood_max_dist: 2.0
       set_initial_pose: true
       initial_pose:
         x: 0.0
         y: 0.0
         z: 0.0
         yaw: 0.0
       tf_broadcast: true
       transform_tolerance: 1.0
       update_min_a: 0.2
       update_min_d: 0.25
       z_hit: 0.5
       z_max: 0.05
       z_rand: 0.5
       z_short: 0.05
       scan_topic: scan

   amcl_map_client:
     ros__parameters:
       use_sim_time: True

   amcl_rclcpp_node:
     ros__parameters:
       use_sim_time: True

   bt_navigator:
     ros__parameters:
       use_sim_time: True
       global_frame: map
       robot_base_frame: base_footprint
       odom_topic: /odom
       bt_loop_duration: 10
       default_server_timeout: 20
       enable_groot_monitoring: True
       groot_zmq_publisher_port: 1666
       groot_zmq_server_port: 1667
       default_nav_through_poses_bt_xml: /opt/ros/humble/share/nav2_bt_navigator/behavior_trees/navigate_through_poses_w_replanning_and_recovery.xml
       default_nav_to_pose_bt_xml: /opt/ros/humble/share/nav2_bt_navigator/behavior_trees/navigate_to_pose_w_replanning_and_recovery.xml
       plugin_lib_names:
         - nav2_compute_path_to_pose_action_bt_node
         - nav2_compute_path_through_poses_action_bt_node
         - nav2_smooth_path_action_bt_node
         - nav2_follow_path_action_bt_node
         - nav2_spin_action_bt_node
         - nav2_wait_action_bt_node
         - nav2_assisted_teleop_action_bt_node
         - nav2_back_up_action_bt_node
         - nav2_drive_on_heading_bt_node
         - nav2_clear_costmap_service_bt_node
         - nav2_is_stuck_condition_bt_node
         - nav2_goal_reached_condition_bt_node
         - nav2_goal_updated_condition_bt_node
         - nav2_globally_updated_goal_condition_bt_node
         - nav2_is_path_valid_condition_bt_node
         - nav2_initial_pose_received_condition_bt_node
         - nav2_reinitialize_global_localization_service_bt_node
         - nav2_rate_controller_bt_node
         - nav2_distance_controller_bt_node
         - nav2_speed_controller_bt_node
         - nav2_truncate_path_action_bt_node
         - nav2_truncate_path_local_action_bt_node
         - nav2_goal_updater_node_bt_node
         - nav2_recovery_node_bt_node
         - nav2_pipeline_sequence_bt_node
         - nav2_round_robin_node_bt_node
         - nav2_transform_available_condition_bt_node
         - nav2_time_expired_condition_bt_node
         - nav2_path_expiring_timer_condition
         - nav2_distance_traveled_condition_bt_node
         - nav2_single_trigger_bt_node
         - nav2_is_battery_low_condition_bt_node
         - nav2_navigate_through_poses_action_bt_node
         - nav2_navigate_to_pose_action_bt_node
         - nav2_remove_passed_goals_action_bt_node
         - nav2_planner_selector_bt_node
         - nav2_controller_selector_bt_node
         - nav2_goal_checker_selector_bt_node
         - nav2_controller_cancel_bt_node
         - nav2_path_longer_on_approach_bt_node
         - nav2_wait_cancel_bt_node
         - nav2_spin_cancel_bt_node
         - nav2_back_up_cancel_bt_node
         - nav2_assisted_teleop_cancel_bt_node
         - nav2_drive_on_heading_cancel_bt_node

   bt_navigator_rclcpp_node:
     ros__parameters:
       use_sim_time: True

   controller_server:
     ros__parameters:
       use_sim_time: True
       controller_frequency: 20.0
       min_x_velocity_threshold: 0.001
       min_y_velocity_threshold: 0.5
       min_theta_velocity_threshold: 0.001
       progress_checker_plugin: "progress_checker"
       goal_checker_plugin: "goal_checker"
       controller_plugins: ["FollowPath"]

       # Humanoid-specific controller - using teb_local_planner for bipedal locomotion
       FollowPath:
         plugin: "nav2_mppi_controller::MPPIController"
         time_steps: 50
         control_horizon: 1.0
         time_delta: 0.2
         vx_std: 0.2
         vy_std: 0.05
         wz_std: 0.3
         vx_max: 0.5
         vx_min: -0.1
         vy_max: 1.0
         wz_max: 1.0
         vx_samples: 20
         vy_samples: 5
         wz_samples: 20
         penalize_negative_velocities: false
         cost_function: "nav2_mppi_controller::CostFunction::Holonomic"
         model_type: "nav2_mppi_controller::ModelType::Holonomic"
         trajectory_visualization_enabled: true

       progress_checker:
         plugin: "nav2_controller::SimpleProgressChecker"
         required_movement_radius: 0.5
         movement_time_allowance: 10.0

       goal_checker:
         plugin: "nav2_controller::SimpleGoalChecker"
         xy_goal_tolerance: 0.25
         yaw_goal_tolerance: 0.25
         stateful: True

   controller_server_rclcpp_node:
     ros__parameters:
       use_sim_time: True

   local_costmap:
     local_costmap:
       ros__parameters:
         update_frequency: 5.0
         publish_frequency: 2.0
         global_frame: odom
         robot_base_frame: base_footprint
         use_sim_time: True
         rolling_window: true
         width: 6
         height: 6
         resolution: 0.05
         robot_radius: 0.3  # Humanoid-specific: larger radius for bipedal robot
         plugins: ["voxel_layer", "inflation_layer"]
         inflation_layer:
           plugin: "nav2_costmap_2d::InflationLayer"
           cost_scaling_factor: 3.0
           inflation_radius: 0.55
         voxel_layer:
           plugin: "nav2_costmap_2d::VoxelLayer"
           enabled: True
           publish_voxel_map: True
           origin_z: 0.0
           z_resolution: 0.2
           z_voxels: 10
           max_obstacle_height: 2.0
           mark_threshold: 0
           observation_sources: scan
           scan:
             topic: /scan
             max_obstacle_height: 2.0
             clearing: True
             marking: True
             data_type: "LaserScan"
             raytrace_max_range: 3.0
             raytrace_min_range: 0.0
             obstacle_max_range: 2.5
             obstacle_min_range: 0.0
         static_layer:
           plugin: "nav2_costmap_2d::StaticLayer"
           map_subscribe_transient_local: True
         always_send_full_costmap: True
     local_costmap_client:
       ros__parameters:
         use_sim_time: True
     local_costmap_rclcpp_node:
       ros__parameters:
         use_sim_time: True

   global_costmap:
     global_costmap:
       ros__parameters:
         update_frequency: 1.0
         publish_frequency: 1.0
         global_frame: map
         robot_base_frame: base_footprint
         use_sim_time: True
         robot_radius: 0.3  # Humanoid-specific: larger radius for bipedal robot
         resolution: 0.05
         track_unknown_space: true
         plugins: ["static_layer", "obstacle_layer", "inflation_layer"]
         obstacle_layer:
           plugin: "nav2_costmap_2d::ObstacleLayer"
           enabled: True
           observation_sources: scan
           scan:
             topic: /scan
             max_obstacle_height: 2.0
             clearing: True
             marking: True
             data_type: "LaserScan"
             raytrace_max_range: 3.0
             raytrace_min_range: 0.0
             obstacle_max_range: 2.5
             obstacle_min_range: 0.0
         static_layer:
           plugin: "nav2_costmap_2d::StaticLayer"
           map_subscribe_transient_local: True
         inflation_layer:
           plugin: "nav2_costmap_2d::InflationLayer"
           cost_scaling_factor: 3.0
           inflation_radius: 0.55
         always_send_full_costmap: True
     global_costmap_client:
       ros__parameters:
         use_sim_time: True
     global_costmap_rclcpp_node:
       ros__parameters:
         use_sim_time: True

   planner_server:
     ros__parameters:
       expected_planner_frequency: 20.0
       use_sim_time: True
       planner_plugins: ["GridBased"]
       GridBased:
         # Using GridBased planner with humanoid-specific parameters
         plugin: "nav2_navfn_planner::NavfnPlanner"
         tolerance: 0.5
         use_astar: false
         allow_unknown: true

   planner_server_rclcpp_node:
     ros__parameters:
       use_sim_time: True

   recoveries_server:
     ros__parameters:
       costmap_topic: local_costmap/costmap_raw
       footprint_topic: local_costmap/published_footprint
       cycle_frequency: 10.0
       recovery_plugins: ["spin", "backup", "wait"]
       recovery_plugin_types: ["nav2_recoveries::Spin", "nav2_recoveries::BackUp", "nav2_recoveries::Wait"]
       spin:
         plugin: "nav2_recoveries::Spin"
         sim_frequency: 10
         angle_instep: 0.05
         angle_tolerance: 0.05
         max_rotational_vel: 0.75
         min_rotational_vel: 0.25
       backup:
         plugin: "nav2_recoveries::BackUp"
         sim_frequency: 10
         backup_vel: -0.1
       wait:
         plugin: "nav2_recoveries::Wait"
         sim_frequency: 10
         wait_duration: 5
   ```

### Task 5: Create a Navigation Launcher

1. Create a launch file (`launch/humanoid_navigation.launch.py`) that combines all navigation components:
   ```python
   import os
   from launch import LaunchDescription
   from launch.actions import DeclareLaunchArgument, RegisterEventHandler
   from launch.conditions import IfCondition
   from launch.event_handlers import OnProcessExit
   from launch.substitutions import LaunchConfiguration, PathJoinSubstitution
   from launch_ros.actions import Node
   from launch_ros.substitutions import FindPackageShare


   def generate_launch_description():
       # Declare launch arguments
       use_sim_time = LaunchConfiguration('use_sim_time')
       params_file = LaunchConfiguration('params_file')
       
       # Declare the launch arguments
       declare_use_sim_time_argument = DeclareLaunchArgument(
           'use_sim_time',
           default_value='true',
           description='Use simulation/Gazebo clock')
       
       declare_params_file_argument = DeclareLaunchArgument(
           'params_file',
           default_value=PathJoinSubstitution([
               FindPackageShare('navigation_exercises'),
               'config',
               'humanoid_nav2_params.yaml'
           ]),
           description='Full path to the ROS2 parameters file to use for all launched nodes')

       # Map server node
       map_server = Node(
           package='nav2_map_server',
           executable='map_server',
           name='map_server',
           output='screen',
           parameters=[{'use_sim_time': use_sim_time},
                      {'yaml_filename': os.path.join(
                          FindPackageShare('navigation_exercises').find('navigation_exercises'),
                          'maps',
                          'simple_map.yaml')}]
       )

       # Lifecycle manager for map server
       lifecycle_manager_map = Node(
           package='nav2_lifecycle_manager',
           executable='lifecycle_manager',
           name='lifecycle_manager_map',
           output='screen',
           parameters=[{'use_sim_time': use_sim_time},
                      {'autostart': True},
                      {'node_names': ['map_server']}]
       )

       # Localization node (AMCL)
       amcl = Node(
           package='nav2_amcl',
           executable='amcl',
           name='amcl',
           output='screen',
           parameters=[params_file]
       )

       # Planner server
       planner_server = Node(
           package='nav2_planner',
           executable='planner_server',
           name='planner_server',
           output='screen',
           parameters=[params_file]
       )

       # Controller server
       controller_server = Node(
           package='nav2_controller',
           executable='controller_server',
           name='controller_server',
           output='screen',
           parameters=[params_file]
       )

       # Behavior tree navigator
       bt_navigator = Node(
           package='nav2_bt_navigator',
           executable='bt_navigator',
           name='bt_navigator',
           output='screen',
           parameters=[params_file]
       )

       # Lifecycle manager for navigation
       lifecycle_manager_nav = Node(
           package='nav2_lifecycle_manager',
           executable='lifecycle_manager',
           name='lifecycle_manager_nav',
           output='screen',
           parameters=[{'use_sim_time': use_sim_time},
                      {'autostart': True},
                      {'node_names': ['planner_server',
                                     'controller_server',
                                     'bt_navigator',
                                     'amcl']}]
       )

       # Simple map server node (for this exercise)
       simple_map_server = Node(
           package='navigation_exercises',
           executable='simple_map_server',
           name='simple_map_server',
           output='screen',
           parameters=[{'use_sim_time': use_sim_time}]
       )

       # Goal publisher node (for this exercise)
       goal_publisher = Node(
           package='navigation_exercises',
           executable='goal_publisher',
           name='goal_publisher',
           output='screen',
           parameters=[{'use_sim_time': use_sim_time}]
       )

       # Create launch description
       ld = LaunchDescription()
       
       # Add the declared launch arguments
       ld.add_action(declare_use_sim_time_argument)
       ld.add_action(declare_params_file_argument)
       
       # Add all nodes
       ld.add_action(simple_map_server)
       ld.add_action(amcl)
       ld.add_action(planner_server)
       ld.add_action(controller_server)
       ld.add_action(bt_navigator)
       ld.add_action(lifecycle_manager_nav)
       ld.add_action(goal_publisher)
       
       return ld
   ```

### Task 6: Update setup.py

1. Update the setup.py file:
   ```python
   from setuptools import find_packages, setup

   package_name = 'navigation_exercises'

   setup(
       name=package_name,
       version='0.0.0',
       packages=find_packages(exclude=['test']),
       data_files=[
           ('share/ament_index/resource_index/packages',
           ['resource/' + package_name]),
           ('share/' + package_name, ['package.xml']),
       ],
       install_requires=['setuptools'],
       zip_safe=True,
       maintainer='your_name',
       maintainer_email='your_email@example.com',
       description='Examples of navigation implementations in ROS 2 for humanoid robots',
       license='Apache-2.0',
       tests_require=['pytest'],
       entry_points={
           'console_scripts': [
               'simple_map_server = navigation_exercises.map_server_node:main',
               'goal_publisher = navigation_exercises.goal_publisher:main',
           ],
       },
   )
   ```

### Task 7: Create a Path Planning Evaluator

1. Create an evaluation node (`path_evaluator.py`) to assess navigation performance:
   ```python
   import rclpy
   from rclpy.node import Node
   from nav_msgs.msg import Path
   from geometry_msgs.msg import PoseStamped, Point
   from visualization_msgs.msg import Marker
   import numpy as np
   import matplotlib.pyplot as plt
   from std_msgs.msg import ColorRGBA


   class PathEvaluator(Node):

       def __init__(self):
           super().__init__('path_evaluator')
           
           # Subscription to planned paths
           self.path_subscription = self.create_subscription(
               Path,
               '/plan',
               self.path_callback,
               10)
           
           # Publisher for visualization markers
           self.marker_publisher = self.create_publisher(Marker, '/path_analysis', 10)
           
           # Store path statistics
           self.path_lengths = []
           self.smoothness_scores = []
           
           # Set a timer to periodically evaluate paths
           self.timer = self.create_timer(2.0, self.analysis_callback)
           
           self.get_logger().info('Path Evaluator node started')

       def path_callback(self, msg):
           if len(msg.poses) < 2:
               return
               
           # Calculate path length
           total_length = 0.0
           points = []
           for pose_stamped in msg.poses:
               points.append([pose_stamped.pose.position.x, 
                             pose_stamped.pose.position.y])
               if len(points) > 1:
                   dx = points[-1][0] - points[-2][0]
                   dy = points[-1][1] - points[-2][1]
                   total_length += np.sqrt(dx*dx + dy*dy)
           
           self.path_lengths.append(total_length)
           
           # Calculate smoothness (simplified: average angle change)
           if len(points) >= 3:
               angle_changes = []
               for i in range(1, len(points)-1):
                   v1 = np.array(points[i]) - np.array(points[i-1])
                   v2 = np.array(points[i+1]) - np.array(points[i])
                   
                   # Calculate angle between consecutive segments
                   cos_angle = np.dot(v1, v2) / (np.linalg.norm(v1) * np.linalg.norm(v2))
                   cos_angle = np.clip(cos_angle, -1.0, 1.0)  # Clamp to avoid numerical errors
                   angle = np.arccos(cos_angle)
                   angle_changes.append(angle)
               
               smoothness = 1.0 - (np.mean(angle_changes) / np.pi)  # Higher is smoother
               self.smoothness_scores.append(smoothness)
               
               self.get_logger().info(f'Path stats: Length={total_length:.2f}m, Smoothness={smoothness:.3f}')
           
           # Publish visualization marker
           self.publish_path_marker(msg)

       def publish_path_marker(self, path_msg):
           marker = Marker()
           marker.header = path_msg.header
           marker.ns = "path_analysis"
           marker.id = 0
           marker.type = Marker.LINE_STRIP
           marker.action = Marker.ADD
           
           # Set the scale of the marker
           marker.scale.x = 0.05  # Line width
           
           # Set the color (blue)
           marker.color.r = 0.0
           marker.color.g = 0.0
           marker.color.b = 1.0
           marker.color.a = 0.8
           
           # Set the points of the line
           for pose_stamped in path_msg.poses:
               point = Point()
               point.x = pose_stamped.pose.position.x
               point.y = pose_stamped.pose.position.y
               point.z = 0.05  # Slightly above ground for visibility
               marker.points.append(point)
           
           self.marker_publisher.publish(marker)

       def analysis_callback(self):
           if self.path_lengths:
               avg_length = np.mean(self.path_lengths[-10:]) if len(self.path_lengths) >= 10 else np.mean(self.path_lengths)
               self.get_logger().info(f'Average path length (last 10): {avg_length:.2f}m')
           
           if self.smoothness_scores:
               avg_smoothness = np.mean(self.smoothness_scores[-10:]) if len(self.smoothness_scores) >= 10 else np.mean(self.smoothness_scores)
               self.get_logger().info(f'Average path smoothness (last 10): {avg_smoothness:.3f}')


   def main(args=None):
       rclpy.init(args=args)
       evaluator = PathEvaluator()
       
       try:
           rclpy.spin(evaluator)
       except KeyboardInterrupt:
           # Plot results when interrupted
           if evaluator.path_lengths:
               plt.figure(figsize=(12, 5))
               
               plt.subplot(1, 2, 1)
               plt.plot(evaluator.path_lengths, 'b-', linewidth=2)
               plt.title('Path Length Over Time')
               plt.xlabel('Path Index')
               plt.ylabel('Length (m)')
               plt.grid(True)
               
               if evaluator.smoothness_scores:
                   plt.subplot(1, 2, 2)
                   plt.plot(evaluator.smoothness_scores, 'g-', linewidth=2)
                   plt.title('Path Smoothness Over Time')
                   plt.xlabel('Path Index')
                   plt.ylabel('Smoothness Score')
                   plt.grid(True)
               
               plt.tight_layout()
               plt.show()
       
       evaluator.destroy_node()
       rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

2. Add the evaluator to setup.py:
   ```python
   entry_points={
       'console_scripts': [
           'simple_map_server = navigation_exercises.map_server_node:main',
           'goal_publisher = navigation_exercises.goal_publisher:main',
           'path_evaluator = navigation_exercises.path_evaluator:main',
       ],
   },
   ```

### Task 8: Build and Test the Navigation System

1. Build your package:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select navigation_exercises
   source install/setup.bash
   ```

2. Test the navigation system (you'll need to run this with a simulated robot):
   ```bash
   ros2 launch navigation_exercises humanoid_navigation.launch.py
   ```

3. In another terminal, run the path evaluator:
   ```bash
   ros2 run navigation_exercises path_evaluator
   ```

## Assessment

Complete the following to verify your understanding:

1. Modify the navigation parameters to be more suitable for humanoid-specific locomotion (adjusting for balance, step constraints, etc.)
2. Implement a custom costmap layer that accounts for humanoid-specific terrain traversability
3. Test navigation success rate in different simulated environments (narrow passages, cluttered spaces)
4. Evaluate how different path planning algorithms (NavFn, TEb, etc.) perform for humanoid robots
5. Document the differences between wheeled robot navigation and humanoid navigation requirements

## Resources

- [Navigation2 Documentation](https://navigation.ros.org/)
- [Nav2 Configuration Guide](https://navigation.ros.org/configuration/index.html)
- [Humanoid Robot Navigation](https://www.researchgate.net/publication/224196119_Navigation_for_Humanoid_Robots)
- [ROS 2 Navigation Tutorials](https://docs.ros.org/en/humble/Tutorials/Navigation/Navigation2-On-A-Robot.html)