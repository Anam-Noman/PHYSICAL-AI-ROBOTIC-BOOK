# VSLAM Exercise

## Objective

In this exercise, you will implement Visual SLAM (VSLAM) for robot mapping and localization using Isaac ROS packages, understand the principles of simultaneous localization and mapping, and evaluate the quality of generated maps.

## Prerequisites

- Completed Modules 1 and 2
- NVIDIA Isaac Sim installed (or access to Isaac ROS packages)
- ROS 2 Humble Hawksbill
- Access to NVIDIA GPU with CUDA support

## Tasks

### Task 1: Set Up Isaac ROS VSLAM

1. Verify Isaac ROS packages installation:
   ```bash
   # Check for Isaac ROS packages
   apt list --installed | grep isaac
   ```

2. Create a new ROS 2 package for VSLAM experiments:
   ```bash
   cd ~/ros2_ws/src
   ros2 pkg create --build-type ament_python vslam_exercises
   cd vslam_exercises
   ```

3. Create the necessary directory structure:
   ```bash
   mkdir -p vslam_exercises/launch
   mkdir -p vslam_exercises/config
   ```

### Task 2: Create a Camera Integration Node

1. Create a node (`camera_publisher.py`) to simulate or publish camera data:
   ```python
   import rclpy
   from rclpy.node import Node
   from sensor_msgs.msg import Image, CameraInfo
   from cv_bridge import CvBridge
   import cv2
   import numpy as np
   import time


   class CameraPublisher(Node):

       def __init__(self):
           super().__init__('camera_publisher')

           # Create publishers
           self.image_publisher = self.create_publisher(Image, 'camera/image_raw', 10)
           self.info_publisher = self.create_publisher(CameraInfo, 'camera/camera_info', 10)

           # Create CV Bridge
           self.bridge = CvBridge()

           # Timer to publish images at regular intervals
           timer_period = 0.1  # 10 Hz
           self.timer = self.create_timer(timer_period, self.timer_callback)

           # Create a simple test pattern for simulation
           self.frame_id = 0

           # Camera parameters (for a typical RGB camera)
           self.camera_info = CameraInfo()
           self.camera_info.width = 640
           self.camera_info.height = 480
           self.camera_info.k = [615.0, 0.0, 320.0,  # fx, 0, cx
                                0.0, 615.0, 240.0,  # 0, fy, cy
                                0.0, 0.0, 1.0]      # 0, 0, 1
           self.camera_info.p = [615.0, 0.0, 320.0, 0.0,   # fx, 0, cx, 0
                                0.0, 615.0, 240.0, 0.0,   # 0, fy, cy, 0
                                0.0, 0.0, 1.0, 0.0]      # 0, 0, 1, 0
           self.camera_info.distortion_model = "plumb_bob"
           self.camera_info.d = [0.0, 0.0, 0.0, 0.0, 0.0]  # No distortion

           self.get_logger().info('Camera Publisher node started')

       def timer_callback(self):
           # Create a simple test image with geometric shapes
           image = np.zeros((480, 640, 3), dtype=np.uint8)

           # Add some geometric shapes to make features detectable
           color = ((self.frame_id * 7) % 255, (self.frame_id * 13) % 255, (self.frame_id * 23) % 255)
           cv2.rectangle(image, (50 + self.frame_id % 100, 50), (200, 200), color, 2)
           cv2.circle(image, (400, 300), 50, (255, 0, 0), -1)
           cv2.line(image, (100, 400), (500, 400), (0, 255, 0), 3)

           # Publish the image
           image_msg = self.bridge.cv2_to_imgmsg(image, encoding="bgr8")
           image_msg.header.stamp = self.get_clock().now().to_msg()
           image_msg.header.frame_id = 'camera_frame_{}'.format(self.frame_id)

           self.image_publisher.publish(image_msg)

           # Publish camera info
           self.camera_info.header.stamp = image_msg.header.stamp
           self.camera_info.header.frame_id = image_msg.header.frame_id
           self.info_publisher.publish(self.camera_info)

           self.frame_id += 1

           self.get_logger().info('Published image frame {}'.format(self.frame_id))


   def main(args=None):
       rclpy.init(args=args)
       camera_publisher = CameraPublisher()
       rclpy.spin(camera_publisher)
       camera_publisher.destroy_node()
       rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

### Task 3: Create a VSLAM Processing Node

1. Create a node (`vslam_processor.py`) to simulate the VSLAM pipeline:
   ```python
   import rclpy
   from rclpy.node import Node
   from sensor_msgs.msg import Image
   from geometry_msgs.msg import PoseStamped
   from nav_msgs.msg import Odometry
   from cv_bridge import CvBridge
   import cv2
   import numpy as np
   import tf2_ros
   from geometry_msgs.msg import TransformStamped


   class VSLAMProcessor(Node):

       def __init__(self):
           super().__init__('vslam_processor')

           # Create subscription to camera data
           self.image_subscription = self.create_subscription(
               Image,
               'camera/image_raw',
               self.image_callback,
               10)
           self.image_subscription  # prevent unused variable warning

           # Create publishers for pose and odometry
           self.pose_publisher = self.create_publisher(PoseStamped, 'visual_slam/pose', 10)
           self.odom_publisher = self.create_publisher(Odometry, 'visual_slam/odometry', 10)

           # Create TF broadcaster
           self.tf_broadcaster = tf2_ros.TransformBroadcaster(self)

           # CV Bridge
           self.bridge = CvBridge()

           # Track robot position
           self.position_x = 0.0
           self.position_y = 0.0
           self.position_z = 0.0
           self.orientation_w = 1.0

           # For feature tracking simulation
           self.prev_gray = None
           self.lk_params = dict(winSize=(15, 15),
                                maxLevel=2,
                                criteria=(cv2.TERM_CRITERIA_EPS | cv2.TERM_CRITERIA_COUNT, 10, 0.03))

           self.get_logger().info('VSLAM Processor node started')

       def image_callback(self, msg):
           try:
               # Convert ROS image to OpenCV
               cv_image = self.bridge.imgmsg_to_cv2(msg, "bgr8")
               gray = cv2.cvtColor(cv_image, cv2.COLOR_BGR2GRAY)

               # Simulate feature detection and tracking using Lucas-Kanade
               if self.prev_gray is not None:
                   # Find features in the previous frame
                   prev_features = cv2.goodFeaturesToTrack(self.prev_gray,
                                                          maxCorners=100,
                                                          qualityLevel=0.3,
                                                          minDistance=7,
                                                          blockSize=7)

                   if prev_features is not None:
                       # Calculate optical flow
                       curr_features, status, err = cv2.calcOpticalFlowPyrLK(
                           self.prev_gray, gray, prev_features, None, **self.lk_params)

                       # Select good points
                       good_new = curr_features[status == 1]
                       good_old = prev_features[status == 1]

                       # Estimate motion based on feature movement
                       if len(good_new) > 10:  # Need sufficient features to estimate motion
                           # Calculate displacement of features (simplified approach)
                           dx = np.mean(good_new[:, 0] - good_old[:, 0])
                           dy = np.mean(good_new[:, 1] - good_old[:, 1])

                           # Convert pixel displacement to metric displacement (simplified)
                           # In a real system, this would involve more complex geometry
                           scale_factor = 0.001  # Adjust as needed
                           self.position_x += dx * scale_factor
                           self.position_y += dy * scale_factor

                           # Add small random walk to simulate drift
                           self.position_x += np.random.normal(0, 0.01)
                           self.position_y += np.random.normal(0, 0.01)


               # Update previous frame
               self.prev_gray = gray.copy()

               # Publish pose
               pose_msg = PoseStamped()
               pose_msg.header.stamp = msg.header.stamp
               pose_msg.header.frame_id = "map"
               pose_msg.pose.position.x = self.position_x
               pose_msg.pose.position.y = self.position_y
               pose_msg.pose.position.z = self.position_z
               pose_msg.pose.orientation.w = self.orientation_w

               self.pose_publisher.publish(pose_msg)

               # Publish odometry
               odom_msg = Odometry()
               odom_msg.header.stamp = msg.header.stamp
               odom_msg.header.frame_id = "map"
               odom_msg.child_frame_id = "camera_frame"
               odom_msg.pose.pose = pose_msg.pose

               # Add simple velocity estimate (simplified)
               odom_msg.twist.twist.linear.x = abs(dx * scale_factor) / 0.1 if 'dx' in locals() else 0.0

               self.odom_publisher.publish(odom_msg)

               # Broadcast TF transform
               t = TransformStamped()
               t.header.stamp = msg.header.stamp
               t.header.frame_id = "map"
               t.child_frame_id = "camera_frame"
               t.transform.translation.x = self.position_x
               t.transform.translation.y = self.position_y
               t.transform.translation.z = self.position_z
               t.transform.rotation.w = self.orientation_w

               self.tf_broadcaster.sendTransform(t)

               self.get_logger().info('VSLAM: x={:.2f}, y={:.2f}'.format(self.position_x, self.position_y))

           except Exception as e:
               self.get_logger().error('Error processing image: {}'.format(str(e)))


   def main(args=None):
       rclpy.init(args=args)
       vslam_processor = VSLAMProcessor()
       rclpy.spin(vslam_processor)
       vslam_processor.destroy_node()
       rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

### Task 4: Update setup.py

1. Update the package setup file (`setup.py`):
   ```python
   from setuptools import find_packages, setup

   package_name = 'vslam_exercises'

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
       description='Examples of VSLAM implementations in ROS 2',
       license='Apache-2.0',
       tests_require=['pytest'],
       entry_points={
           'console_scripts': [
               'camera_publisher = vslam_exercises.camera_publisher:main',
               'vslam_processor = vslam_exercises.vslam_processor:main',
           ],
       },
   )
   ```

### Task 5: Create a Launch File for VSLAM System

1. Create a launch file (`vslam_system.launch.py`):
   ```python
   from launch import LaunchDescription
   from launch_ros.actions import Node
   from ament_index_python.packages import get_package_share_directory
   import os


   def generate_launch_description():
       # Camera publisher node
       camera_publisher = Node(
           package='vslam_exercises',
           executable='camera_publisher',
           name='camera_publisher',
           output='screen'
       )

       # VSLAM processor node
       vslam_processor = Node(
           package='vslam_exercises',
           executable='vslam_processor',
           name='vslam_processor',
           output='screen'
       )

       # RViz node for visualization
       rviz_config = os.path.join(
           get_package_share_directory('vslam_exercises'),
           'config',
           'vslam_config.rviz'
       )

       rviz = Node(
           package='rviz2',
           executable='rviz2',
           name='rviz2',
           arguments=['-d', rviz_config],
           output='screen'
       )

       return LaunchDescription([
           camera_publisher,
           vslam_processor,
           # rviz  # Uncomment if you create the rviz config file
       ])
   ```

2. Create a basic RViz configuration file (`config/vslam_config.rviz`):
   ```yaml
   Panels:
     - Class: rviz_common/Displays
       Help Height: 85
       Name: Displays
       Property Tree Widget:
         Expanded:
           - /Global Options1
           - /Status1
           - /Image1
           - /Pose1
           - /Odometry1
         Splitter Ratio: 0.5
       Tree Height: 464
     - Class: rviz_common/Selection
       Name: Selection
     - Class: rviz_common/Tool Properties
       Expanded:
         - /2D Goal Pose1
         - /Publish Point1
       Name: Tool Properties
       Splitter Ratio: 0.5886790156364441
     - Class: rviz_common/Views
       Expanded:
         - /Current View1
       Name: Views
       Splitter Ratio: 0.5
   Visualization Manager:
     Class: ""
     Displays:
       - Alpha: 0.5
         Cell Size: 1
         Class: rviz_default_plugins/Grid
         Color: 160; 160; 164
         Enabled: true
         Line Style:
           Line Width: 0.029999999329447746
           Value: Lines
         Name: Grid
         Normal Cell Count: 0
         Offset:
           X: 0
           Y: 0
           Z: 0
         Plane: XY
         Plane Cell Count: 10
         Reference Frame: &lt;Fixed Frame&gt;
         Value: true
       - Class: rviz_default_plugins/Image
         Enabled: true
         Max Value: 1
         Median window: 5
         Min Value: 0
         Name: Image
         Normalize Range: true
         Topic:
           Depth: 5
           Durability Policy: Volatile
           History Policy: Keep Last
           Reliability Policy: Reliable
           Value: /camera/image_raw
         Value: true
       - Class: rviz_default_plugins/Pose
         Color: 255; 25; 0
         Enabled: true
         Head Length: 0.30000001192092896
         Head Radius: 0.10000000149011612
         Name: Pose
         Shaft Length: 1
         Shaft Radius: 0.05000000074505806
         Shape: Arrow
         Topic:
           Depth: 5
           Durability Policy: Volatile
           History Policy: Keep Last
           Reliability Policy: Reliable
           Value: /visual_slam/pose
         Value: true
       - Class: rviz_default_plugins/Odometry
         Covariance:
           Orientation:
             Alpha: 0.5
             Color: 255; 25; 0
             Color Style: Unique
             Frame: Local
             Offset: 1
             Scale: 1
             Value: true
           Position:
             Alpha: 0.30000001192092896
             Color: 204; 51; 204
             Scale: 1
             Value: true
         Enabled: true
         Name: Odometry
         Position Tolerance: 0.10000000149011612
         Shape:
           Color: 255; 25; 0
           Head Length: 0.30000001192092896
           Head Radius: 0.10000000149011612
           Shaft Length: 1
           Shaft Radius: 0.05000000074505806
           Value: Arrow
         Topic:
           Depth: 5
           Durability Policy: Volatile
           History Policy: Keep Last
           Reliability Policy: Reliable
           Value: /visual_slam/odometry
         Value: true
     Enabled: true
     Global Options:
       Background Color: 48; 48; 48
       Fixed Frame: map
       Frame Rate: 30
     Name: root
     Tools:
       - Class: rviz_default_plugins/Interact
         Hide Inactive Objects: true
       - Class: rviz_default_plugins/MoveCamera
       - Class: rviz_default_plugins/Select
       - Class: rviz_default_plugins/FocusCamera
       - Class: rviz_default_plugins/Measure
       - Class: rviz_default_plugins/SetInitialPose
         Topic:
           Depth: 5
           Durability Policy: Volatile
           History Policy: Keep Last
           Reliability Policy: Reliable
           Value: /initialpose
       - Class: rviz_default_plugins/SetGoal
         Topic:
           Depth: 5
           Durability Policy: Volatile
           History Policy: Keep Last
           Reliability Policy: Reliable
           Value: /goal_pose
       - Class: rviz_default_plugins/PublishPoint
         Single click: true
         Topic:
           Depth: 5
           Durability Policy: Volatile
           History Policy: Keep Last
           Reliability Policy: Reliable
           Value: /clicked_point
     Transformation:
       Current:
         Class: rviz_default_plugins/TF
     Value: true
     Views:
       Current:
         Class: rviz_default_plugins/Orbit
         Distance: 10
         Enable Stereo Rendering:
           Stereo Eye Separation: 0.05999999865889549
           Stereo Focal Distance: 1
           Swap Stereo Eyes: false
           Value: false
         Focal Point:
           X: 0
           Y: 0
           Z: 0
         Focal Shape Fixed Size: true
           Focal Shape Size: 0.05000000074505806
         Invert Z Axis: false
         Name: Current View
         Near Clip Distance: 0.009999999776482582
         Pitch: 0.5
         Target Frame: &lt;Fixed Frame&gt;
         Value: Orbit (rviz)
         Yaw: 0.5
       Saved: ~
   Window Geometry:
     Displays:
       collapsed: false
     Height: 846
     Hide Left Dock: false
     Hide Right Dock: false
     Image:
       collapsed: false
     QMainWindow State: 000000ff00000000fd000000040000000000000156000002b4fc0200000008fb0000001200530065006c0065006300740069006f006e00000001e10000009b0000005c00fffffffb0000001e0054006f006f006c002000500072006f007000650072007400690065007302000001ed000001df00000185000000a3fb000000120056006900650077007300200054006f006f02000001df000002110000018500000122fb000000200054006f006f006c002000500072006f0070006500720074006900650073003203000002880000011d000002210000017afb000000100044006900730070006c006100790073010000003d000002b4000000c900fffffffb0000002000730065006c0065006300740069006f006e00200062007500660066006500720200000138000000aa0000023a00000294fb00000014005700690064006500530074006500720065006f02000000e6000000d2000003ee0000030bfb0000000c004b0069006e0065006300740200000186000001060000030c00000261000000010000010f000002b4fc0200000003fb0000001e0054006f006f006c002000500072006f00700065007200740069006500730100000041000000780000000000000000fb0000000a00560069006500770073010000003d000002b4000000a400fffffffb0000001200530065006c0065006300740069006f006e010000025a000000b200000000000000000000000200000490000000a9fc0100000001fb0000000a00560069006500770073030000004e00000080000002e10000019700000003000004420000003efc0100000002fb0000000800540069006d00650100000000000004420000000000000000fb0000000800540069006d00650100000000000004500000000000000000000003a3000002b400000004000000040000000800000008fc0000000100000002000000010000000a0054006f006f006c00730100000000ffffffff0000000000000000
     Width: 1200
     X: 72
     Y: 60
   ```

### Task 6: Build and Test the VSLAM System

1. Build your package:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select vslam_exercises
   source install/setup.bash
   ```

2. Run the VSLAM system:
   ```bash
   ros2 launch vslam_exercises vslam_system.launch.py
   ```

3. In another terminal, visualize the results:
   ```bash
   # View camera images
   ros2 run rqt_image_view rqt_image_view

   # View pose and odometry
   rviz2
   ```

### Task 7: Evaluate Map Quality and Localization Accuracy

1. Create an evaluation script (`evaluate_vslam.py`) to analyze the performance:
   ```python
   #!/usr/bin/env python3
   import rclpy
   from rclpy.node import Node
   from geometry_msgs.msg import PoseStamped
   import numpy as np
   import matplotlib.pyplot as plt


   class VSLEvaluator(Node):

       def __init__(self):
           super().__init__('vslam_evaluator')

           # Subscription to SLAM pose
           self.pose_subscription = self.create_subscription(
               PoseStamped,
               'visual_slam/pose',
               self.pose_callback,
               10)

           # Store trajectory
           self.trajectory_x = []
           self.trajectory_y = []
           self.timestamps = []

           # Set a timer to periodically evaluate performance
           self.timer = self.create_timer(5.0, self.evaluation_callback)

           self.get_logger().info('VSLAM Evaluator node started')

       def pose_callback(self, msg):
           self.trajectory_x.append(msg.pose.position.x)
           self.trajectory_y.append(msg.pose.position.y)
           self.timestamps.append(msg.header.stamp.sec + msg.header.stamp.nanosec / 1e9)

       def evaluation_callback(self):
           if len(self.trajectory_x) > 1:
               # Calculate trajectory length
               dists = []
               for i in range(1, len(self.trajectory_x)):
                   dx = self.trajectory_x[i] - self.trajectory_x[i-1]
                   dy = self.trajectory_y[i] - self.trajectory_y[i-1]
                   dists.append(np.sqrt(dx*dx + dy*dy))

               total_distance = sum(dists)
               avg_step = np.mean(dists) if dists else 0

               self.get_logger().info('Trajectory stats: Total distance={:.2f}m, Avg step={:.3f}m'.format(total_distance, avg_step))

               # Calculate displacement from start
               start_x, start_y = self.trajectory_x[0], self.trajectory_y[0]
               end_x, end_y = self.trajectory_x[-1], self.trajectory_y[-1]
               displacement = np.sqrt((end_x-start_x)**2 + (end_y-start_y)**2)

               self.get_logger().info('Displacement from start: {:.2f}m'.format(displacement))

               # Check for loop closures (simplified)
               # In a real system, we'd check if the robot returns to a previously visited location
               if len(self.trajectory_x) > 20:  # Only check after some trajectory
                   recent_poses = list(zip(self.trajectory_x[-10:], self.trajectory_y[-10:]))
                   historical_poses = list(zip(self.trajectory_x[:-10], self.trajectory_y[:-10]))

                   for recent in recent_poses:
                       for historical in historical_poses:
                           dist = np.sqrt((recent[0] - historical[0])**2 + (recent[1] - historical[1])**2)
                           if dist < 0.5:  # Threshold for considering a loop closure
                               self.get_logger().info('Potential loop closure detected at {}, corresponding to {}'.format(recent, historical))
                               break


   def main(args=None):
       rclpy.init(args=args)
       evaluator = VSLEvaluator()

       try:
           rclpy.spin(evaluator)
       except KeyboardInterrupt:
           # Plot trajectory when interrupted
           if evaluator.trajectory_x:
               plt.figure(figsize=(10, 8))
               plt.plot(evaluator.trajectory_x, evaluator.trajectory_y, 'b-', linewidth=2, label='Trajectory')
               plt.plot(evaluator.trajectory_x[0], evaluator.trajectory_y[0], 'go', markersize=10, label='Start')
               plt.plot(evaluator.trajectory_x[-1], evaluator.trajectory_y[-1], 'ro', markersize=10, label='End')
               plt.title('VSLAM Trajectory')
               plt.xlabel('X Position (m)')
               plt.ylabel('Y Position (m)')
               plt.legend()
               plt.grid(True)
               plt.axis('equal')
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
           'camera_publisher = vslam_exercises.camera_publisher:main',
           'vslam_processor = vslam_exercises.vslam_processor:main',
           'vslam_evaluator = vslam_exercises.evaluate_vslam:main',
       ],
   },
   ```

3. Rebuild and test:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select vslam_exercises
   source install/setup.bash

   # Run the system
   ros2 launch vslam_exercises vslam_system.launch.py

   # In another terminal, run the evaluator
   ros2 run vslam_exercises vslam_evaluator
   ```

## Assessment

Complete the following to verify your understanding:

1. Implement a more sophisticated VSLAM algorithm (e.g., using ORB-SLAM or similar)
2. Evaluate how different lighting conditions affect SLAM performance (in simulation)
3. Test the VSLAM system in different simulated environments (corridors, wide spaces)
4. Analyze the impact of camera parameters (resolution, FOV, noise) on SLAM quality
5. Document the computational requirements and real-time performance of your VSLAM implementation

## Resources

- [Isaac ROS Visual SLAM](https://nvidia-isaac-ros.github.io/released/packages/visual_slam/index.html)
- [ORB-SLAM Documentation](https://github.com/UZ-SLAMLab/ORB_SLAM3)
- [Visual SLAM: What is it and how does it work?](https://www.mathworks.com/discovery/visual-slam.html)
- [Robot Mapping and Navigation](https://en.wikipedia.org/wiki/Simultaneous_localization_and_mapping)