# Sensor Simulation Exercise

## Objective

In this exercise, you will implement sensor simulation for LiDAR, cameras, and IMUs in both Gazebo and Unity, compare the outputs, and understand the characteristics of different simulation approaches.

## Prerequisites

- Completed Week 1-2 of Module 1 (ROS 2 fundamentals)
- Completed Week 6-7 content of Module 2
- Gazebo Classic/11+ installed
- Basic understanding of Unity if attempting Unity portion

## Tasks

### Task 1: Implement LiDAR Simulation in Gazebo

1. Update your humanoid robot model to include a LiDAR sensor by adding this to your SDF file:

   ```xml
   <!-- Add this inside the head link of your humanoid model -->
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

2. Create a ROS 2 node to visualize and analyze the LiDAR data:

   ```python
   # ~/ros2_ws/src/robot_nodes_exercises/sensor_analyzer.py
   import rclpy
   from rclpy.node import Node
   from sensor_msgs.msg import LaserScan
   import matplotlib.pyplot as plt
   import numpy as np
   import threading
   import time
   
   class SensorAnalyzer(Node):
       def __init__(self):
           super().__init__('sensor_analyzer')
           
           # Create subscription to LiDAR topic
           self.lidar_subscription = self.create_subscription(
               LaserScan,
               '/humanoid_simple/scan',
               self.lidar_callback,
               10)
           self.lidar_subscription  # prevent unused variable warning
           
           # Store laser scan data
           self.scan_data = None
           self.scan_lock = threading.Lock()
           
           # Timer to periodically analyze data
           self.timer = self.create_timer(2.0, self.analysis_callback)
           
           # Initialize plot
           plt.ion()  # Interactive mode
           self.fig, self.ax = plt.subplots(figsize=(8, 6))
           self.ax.set_title('Laser Scan Visualization')
           self.ax.set_xlabel('X position (m)')
           self.ax.set_ylabel('Y position (m)')
           self.ax.grid(True)
           
           self.get_logger().info('Sensor Analyzer node started')
       
       def lidar_callback(self, msg):
           with self.scan_lock:
               self.scan_data = msg
       
       def analysis_callback(self):
           with self.scan_lock:
               if self.scan_data is not None:
                   # Convert ranges to x,y coordinates
                   angles = np.array([
                       self.scan_data.angle_min + i * self.scan_data.angle_increment 
                       for i in range(len(self.scan_data.ranges))
                   ])
                   ranges = np.array(self.scan_data.ranges)
                   
                   # Filter out invalid ranges
                   valid_indices = (ranges >= self.scan_data.range_min) & (ranges <= self.scan_data.range_max)
                   valid_angles = angles[valid_indices]
                   valid_ranges = ranges[valid_indices]
                   
                   # Convert to Cartesian coordinates
                   x_coords = valid_ranges * np.cos(valid_angles)
                   y_coords = valid_ranges * np.sin(valid_angles)
                   
                   # Clear previous plot
                   self.ax.clear()
                   self.ax.scatter(x_coords, y_coords, s=1)
                   self.ax.set_title('Laser Scan Visualization')
                   self.ax.set_xlabel('X position (m)')
                   self.ax.set_ylabel('Y position (m)')
                   self.ax.grid(True)
                   self.ax.set_aspect('equal')
                   
                   plt.draw()
                   plt.pause(0.01)
                   
                   # Log some statistics
                   if valid_ranges.size > 0:
                       min_distance = np.min(valid_ranges)
                       self.get_logger().info(f'Min distance to obstacle: {min_distance:.2f}m')
   
   def main(args=None):
       rclpy.init(args=args)
       sensor_analyzer = SensorAnalyzer()
       
       try:
           rclpy.spin(sensor_analyzer)
       except KeyboardInterrupt:
           pass
       finally:
           sensor_analyzer.destroy_node()
           rclpy.shutdown()
           plt.ioff()  # Turn off interactive mode
           plt.show()  # Show final plot
   
   if __name__ == '__main__':
       main()
   ```

### Task 2: Update setup.py with the new executable

1. Add the new executable to `setup.py`:

   ```python
   entry_points={
       'console_scripts': [
           'talker = robot_nodes_exercises.talker:main',
           'listener = robot_nodes_exercises.listener:main',
           'sensor_publisher = robot_nodes_exercises.sensor_publisher:main',
           'robot_controller = robot_nodes_exercises.robot_controller:main',
           'ai_agent = robot_nodes_exercises.ai_agent:main',
           'sensor_analyzer = robot_nodes_exercises.sensor_analyzer:main',
       ],
   },
   ```

2. Build the package:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select robot_nodes_exercises
   source install/setup.bash
   ```

### Task 3: Implement Camera Simulation in Gazebo

1. Add a camera sensor to your humanoid model's head in the SDF file:

   ```xml
   <!-- Add this inside the head link of your humanoid model -->
   <sensor name="camera" type="camera">
     <pose>0.15 0 0 0 0 0</pose>
     <camera name="head_camera">
       <horizontal_fov>1.047</horizontal_fov>  <!-- 60 degrees -->
       <image>
         <width>640</width>
         <height>480</height>
         <format>R8G8B8</format>
       </image>
       <clip>
         <near>0.1</near>
         <far>30.0</far>
       </clip>
     </camera>
     <plugin name="camera_controller" filename="libgazebo_ros_camera.so">
       <ros>
         <namespace>/humanoid_simple</namespace>
         <remapping>~/image_raw:=image</remapping>
         <remapping>~/camera_info:=camera_info</remapping>
       </ros>
       <camera_name>head_camera</camera_name>
       <frame_name>head_camera_frame</frame_name>
       <hack_baseline>0.07</hack_baseline>
       <distortion_k1>0.0</distortion_k1>
       <distortion_k2>0.0</distortion_k2>
       <distortion_k3>0.0</distortion_k3>
       <distortion_t1>0.0</distortion_t1>
       <distortion_t2>0.0</distortion_t2>
     </plugin>
   </sensor>
   ```

### Task 4: Implement IMU Simulation in Gazebo

1. Add an IMU sensor to your torso in the SDF file:

   ```xml
   <!-- Add this inside the torso link of your humanoid model -->
   <sensor name="imu_sensor" type="imu">
     <pose>0 0 0 0 0 0</pose>
     <plugin name="imu_plugin" filename="libgazebo_ros_imu_sensor.so">
       <ros>
         <namespace>/humanoid_simple</namespace>
         <remapping>~/out:=imu</remapping>
       </ros>
       <initial_orientation_as_reference>false</initial_orientation_as_reference>
     </plugin>
     <always_on>true</always_on>
     <update_rate>100</update_rate>
     <imu>
       <angular_velocity>
         <x>
           <noise type="gaussian">
             <mean>0.0</mean>
             <stddev>2e-4</stddev>
           </noise>
         </x>
         <y>
           <noise type="gaussian">
             <mean>0.0</mean>
             <stddev>2e-4</stddev>
           </noise>
         </y>
         <z>
           <noise type="gaussian">
             <mean>0.0</mean>
             <stddev>2e-4</stddev>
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
   ```

### Task 5: Create a Sensor Fusion Node

1. Create a node that subscribes to multiple sensors and fuses the data:

   ```python
   # ~/ros2_ws/src/robot_nodes_exercises/sensor_fusion.py
   import rclpy
   from rclpy.node import Node
   from sensor_msgs.msg import LaserScan, Imu, Image
   from geometry_msgs.msg import PointStamped
   import numpy as np
   import threading
   from cv_bridge import CvBridge
   import cv2
   
   class SensorFusionNode(Node):
       def __init__(self):
           super().__init__('sensor_fusion_node')
           
           # Subscriptions to different sensors
           self.lidar_subscription = self.create_subscription(
               LaserScan, '/humanoid_simple/scan', self.lidar_callback, 10)
           self.imu_subscription = self.create_subscription(
               Imu, '/humanoid_simple/imu', self.imu_callback, 10)
           self.camera_subscription = self.create_subscription(
               Image, '/humanoid_simple/image', self.camera_callback, 10)
           
           # Publisher for fused data
           self.fused_data_publisher = self.create_publisher(
               PointStamped, '/humanoid_simple/closest_obstacle', 10)
           
           # Storage for sensor data
           self.lidar_data = None
           self.imu_data = None
           self.camera_data = None
           
           # Lock for thread-safe access
           self.data_lock = threading.Lock()
           
           # CV Bridge for image processing
           self.bridge = CvBridge()
           
           # Timer to periodically process and fuse data
           self.timer = self.create_timer(0.5, self.fusion_callback)
           
           self.get_logger().info('Sensor Fusion node started')
       
       def lidar_callback(self, msg):
           with self.data_lock:
               self.lidar_data = msg
       
       def imu_callback(self, msg):
           with self.data_lock:
               self.imu_data = msg
       
       def camera_callback(self, msg):
           with self.data_lock:
               self.camera_data = msg
       
       def fusion_callback(self):
           with self.data_lock:
               # Process LiDAR data to find closest obstacle
               if self.lidar_data is not None:
                   ranges = np.array(self.lidar_data.ranges)
                   valid_ranges = ranges[(ranges >= self.lidar_data.range_min) & 
                                         (ranges <= self.lidar_data.range_max)]
                   
                   if valid_ranges.size > 0:
                       closest_distance = np.min(valid_ranges)
                       # Create a point representing closest obstacle
                       point_msg = PointStamped()
                       point_msg.header.stamp = self.get_clock().now().to_msg()
                       point_msg.header.frame_id = 'lidar_frame'
                       point_msg.point.x = closest_distance  # Simplified
                       point_msg.point.y = 0.0
                       point_msg.point.z = 0.0
                       
                       self.fused_data_publisher.publish(point_msg)
                       self.get_logger().info(f'Closest obstacle: {closest_distance:.2f}m')
               
               # Process camera data if available
               if self.camera_data is not None:
                   try:
                       cv_image = self.bridge.imgmsg_to_cv2(self.camera_data, 'bgr8')
                       # Simple processing: detect red objects
                       hsv = cv2.cvtColor(cv_image, cv2.COLOR_BGR2HSV)
                       # Define range for red color
                       lower_red = np.array([0, 50, 50])
                       upper_red = np.array([10, 255, 255])
                       mask = cv2.inRange(hsv, lower_red, upper_red)
                       
                       # Count pixels to estimate object size
                       red_pixels = np.sum(mask > 0)
                       if red_pixels > 500:  # Threshold for considering a significant object
                           self.get_logger().info(f'Red object detected: {red_pixels} pixels')
                   except Exception as e:
                       self.get_logger().error(f'Error processing camera data: {str(e)}')
               
               # Process IMU data if available
               if self.imu_data is not None:
                   # Extract orientation (simplified)
                   orientation = self.imu_data.orientation
                   self.get_logger().info(
                       f'IMU orientation - X: {orientation.x:.2f}, Y: {orientation.y:.2f}, Z: {orientation.z:.2f}, W: {orientation.w:.2f}'
                   )
   
   def main(args=None):
       rclpy.init(args=args)
       sensor_fusion_node = SensorFusionNode()
       
       try:
           rclpy.spin(sensor_fusion_node)
       except KeyboardInterrupt:
           pass
       finally:
           sensor_fusion_node.destroy_node()
           rclpy.shutdown()
   
   if __name__ == '__main__':
       main()
   ```

2. Update setup.py to include the new executable:

   ```python
   entry_points={
       'console_scripts': [
           'talker = robot_nodes_exercises.talker:main',
           'listener = robot_nodes_exercises.listener:main',
           'sensor_publisher = robot_nodes_exercises.sensor_publisher:main',
           'robot_controller = robot_nodes_exercises.robot_controller:main',
           'ai_agent = robot_nodes_exercises.ai_agent:main',
           'sensor_analyzer = robot_nodes_exercises.sensor_analyzer:main',
           'sensor_fusion = robot_nodes_exercises.sensor_fusion:main',
       ],
   },
   ```

3. Install the required dependencies:
   ```bash
   pip3 install opencv-python cv-bridge
   ```

4. Build the package again:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select robot_nodes_exercises
   source install/setup.bash
   ```

### Task 6: Compare Simulation Sensors with Real-World Characteristics

1. Create a comparison document analyzing the differences between simulated and real sensors:
   - Noise characteristics
   - Range limitations
   - Update rates
   - Accuracy vs. performance trade-offs

2. Run your simulation and test with the sensor fusion node:
   ```bash
   # Terminal 1: Start Gazebo with your robot
   gazebo --verbose ~/.gazebo/models/humanoid_simple/model.sdf
   
   # Terminal 2: Start the sensor analyzer
   ros2 run robot_nodes_exercises sensor_analyzer
   
   # Terminal 3: Start the sensor fusion node
   ros2 run robot_nodes_exercises sensor_fusion
   ```

## Assessment

Complete the following to verify your understanding:

1. Add a depth camera sensor to your robot and process the depth information
2. Implement a simple SLAM algorithm that uses your simulated sensor data
3. Add noise models to your sensors that better reflect real-world characteristics
4. Compare the performance of your sensors in different simulated environments (indoor vs outdoor)
5. Document the differences between simulated and real sensor data characteristics

## Resources

- [Gazebo Sensors](http://gazebosim.org/tutorials?tut=sensor_hello)
- [ROS 2 Sensor Message Types](https://docs.ros.org/en/humble/Concepts/About-ROS-Interfaces.html#sensor-messages)
- [Robot Operating System (ROS) for Absolute Beginners](https://link.springer.com/book/10.1007/978-1-4842-3405-1)