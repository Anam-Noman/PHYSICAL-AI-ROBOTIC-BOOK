---
title: rclpy Integration Exercise
sidebar_position: 7
---

# rclpy Integration Exercise

## Objective

In this exercise, you will integrate Python-based AI/ML algorithms with your ROS 2 system using rclpy. You'll create a node that takes sensor data, processes it using basic AI techniques, and outputs control commands for a humanoid robot.

## Prerequisites

- Completed Week 3-5 of Module 1
- Working ROS 2 installation with Python
- Basic understanding of machine learning and Python libraries like NumPy
- Completion of URDF modeling exercise

## Task Description

Create a ROS 2 node that integrates AI/ML with robot control using rclpy. The system should:
1. Subscribe to sensor data (simulating inputs from IMU, cameras, LiDAR, etc.)
2. Process the data using simple AI techniques
3. Output control commands to move the humanoid robot
4. Implement basic learning to improve performance over time

## Implementation Steps

### Step 1: Create the Package

```bash
cd ~/physical_ai_ws/src
ros2 pkg create --build-type ament_python ml_robot_controller --dependencies rclpy std_msgs geometry_msgs sensor_msgs
```

### Step 2: Create the AI Controller Node

Create `ml_robot_controller/ml_robot_controller/ai_controller.py`:

```python
import rclpy
from rclpy.node import Node
import numpy as np
import math
from std_msgs.msg import Float64MultiArray
from geometry_msgs.msg import Twist, Vector3
from sensor_msgs.msg import LaserScan, Imu
from nav_msgs.msg import Odometry

class AIController(Node):
    def __init__(self):
        super().__init__('ai_controller')
        
        # Publishers
        self.cmd_vel_publisher = self.create_publisher(Twist, 'cmd_vel', 10)
        
        # Subscribers
        self.laser_subscriber = self.create_subscription(
            LaserScan, 'scan', self.laser_callback, 10)
        self.imu_subscriber = self.create_subscription(
            Imu, 'imu', self.imu_callback, 10)
        self.odom_subscriber = self.create_subscription(
            Odometry, 'odom', self.odom_callback, 10)
        
        # Timer to run the AI controller
        self.timer = self.create_timer(0.1, self.control_loop)
        
        # Robot state variables
        self.laser_data = None
        self.imu_data = None
        self.odom_data = None
        self.target_position = np.array([5.0, 5.0])  # Target coordinates
        self.position = np.array([0.0, 0.0])  # Current position
        
        # AI/ML variables
        self.learning_rate = 0.01
        self.weights = np.random.rand(10) * 0.01  # Initialize small random weights
        self.bias = 0.0
        self.previous_error = 0.0
        self.cumulative_error = 0.0
        
        # Obstacle detection parameters
        self.safe_distance = 0.8  # meters
        
        self.get_logger().info("AI Controller initialized")

    def laser_callback(self, msg):
        # Store laser scan data
        self.laser_data = np.array(msg.ranges)
        # Filter out invalid measurements (inf or nan)
        self.laser_data = np.where(np.isfinite(self.laser_data), self.laser_data, float('inf'))

    def imu_callback(self, msg):
        # Store IMU data
        self.imu_data = msg

    def odom_callback(self, msg):
        # Store odometry data
        self.odom_data = msg
        # Update position
        self.position = np.array([msg.pose.pose.position.x, msg.pose.pose.position.y])

    def get_obstacle_distances(self):
        """Process laser data to get obstacle distances in front, left, right"""
        if self.laser_data is None:
            return 1.0, 1.0, 1.0  # Return safe distance if no data
        
        # Get number of beams
        n = len(self.laser_data)
        
        # Front (center 30 degrees)
        front_start = n // 2 - n // 12  # 15% from center
        front_end = n // 2 + n // 12    # 15% from center
        front_distances = self.laser_data[front_start:front_end]
        front_dist = np.min(front_distances) if len(front_distances) > 0 else float('inf')
        
        # Left (left 30 degrees)
        left_start = n // 12
        left_end = n // 6
        left_distances = self.laser_data[left_start:left_end]
        left_dist = np.min(left_distances) if len(left_distances) > 0 else float('inf')
        
        # Right (right 30 degrees)
        right_start = 5 * n // 6
        right_end = 11 * n // 12
        right_distances = self.laser_data[right_start:right_end]
        right_dist = np.min(right_distances) if len(right_distances) > 0 else float('inf')
        
        # Limit distances to reasonable values
        front_dist = min(front_dist, 5.0)
        left_dist = min(left_dist, 5.0)
        right_dist = min(right_dist, 5.0)
        
        return front_dist, left_dist, right_dist

    def calculate_control_inputs(self):
        """Calculate control inputs based on current sensor data"""
        # Get current state
        front_dist, left_dist, right_dist = self.get_obstacle_distances()
        
        # Calculate direction to target
        target_vec = self.target_position - self.position
        distance_to_target = np.linalg.norm(target_vec)
        target_dir = target_vec / distance_to_target if distance_to_target > 0 else np.array([0.0, 1.0])
        
        # Current heading (simplified - in real robot, get from IMU)
        current_heading = np.array([1.0, 0.0])  # Simplified: always facing x direction
        if self.imu_data is not None:
            # Use orientation from IMU to get actual heading
            pass  # Simplified for this exercise
        
        # Calculate angle to target
        angle_to_target = np.arccos(np.clip(np.dot(current_heading, target_dir), -1.0, 1.0))
        # Determine sign of angle using cross product
        cross_product = current_heading[0] * target_dir[1] - current_heading[1] * target_dir[0]
        if cross_product < 0:
            angle_to_target = -angle_to_target
        
        # Normalize angle to [-pi, pi]
        if angle_to_target > math.pi:
            angle_to_target -= 2 * math.pi
        elif angle_to_target < -math.pi:
            angle_to_target += 2 * math.pi
        
        # Create feature vector for AI model
        # Features: [front_dist, left_dist, right_dist, angle_to_target, dist_to_target, prev_error]
        features = np.array([
            front_dist / 5.0,  # Normalize to [0, 1]
            left_dist / 5.0,
            right_dist / 5.0,
            (angle_to_target + math.pi) / (2 * math.pi),  # Normalize to [0, 1]
            min(distance_to_target / 10.0, 1.0),  # Max distance of 10m
            (self.previous_error + 2.0) / 4.0  # Normalize previous error
        ])
        
        # Add more features for better performance
        extended_features = np.zeros(10)
        extended_features[:6] = features
        extended_features[6] = 1.0  # Bias term
        
        return extended_features, distance_to_target, front_dist

    def predict_control(self, features):
        """Simple neural network prediction for control commands"""
        # Linear combination with sigmoid activation
        output = np.dot(self.weights, features) + self.bias
        # Apply sigmoid to bound output
        output = 1 / (1 + np.exp(-output))
        
        # Convert to linear and angular velocities
        linear_vel = output * 0.5 + 0.2  # Scale to [0.2, 0.7] m/s
        angular_vel = (output - 0.5) * 2.0  # Scale to [-1.0, 1.0] rad/s
        
        return linear_vel, angular_vel

    def update_weights(self, features, error):
        """Update weights using simple gradient descent"""
        # Calculate gradient
        prediction = np.dot(self.weights, features) + self.bias
        sigmoid_deriv = prediction * (1 - prediction)  # Derivative of sigmoid
        
        # Update weights using gradient descent
        self.weights -= self.learning_rate * error * sigmoid_deriv * features
        self.bias -= self.learning_rate * error * sigmoid_deriv

    def control_loop(self):
        """Main control loop that runs periodically"""
        if self.laser_data is None:
            return  # Wait for sensor data
        
        # Calculate control inputs
        features, distance_to_target, front_dist = self.calculate_control_inputs()
        
        # Predict control commands
        linear_vel, angular_vel = self.predict_control(features)
        
        # Adjust for obstacle avoidance
        if front_dist < self.safe_distance:
            # Obstacle in front: reduce linear velocity and turn
            linear_vel *= 0.3
            if front_dist < 0.4:
                # Very close: turn more aggressively
                angular_vel = 1.0 if np.random.random() > 0.5 else -1.0
            else:
                # Moderate distance: turn away from obstacle
                left_dist, right_dist = features[1], features[2]
                angular_vel = 0.5 if left_dist > right_dist else -0.5
        
        # Create and publish Twist message
        cmd_msg = Twist()
        cmd_msg.linear.x = linear_vel
        cmd_msg.angular.z = angular_vel
        
        self.cmd_vel_publisher.publish(cmd_msg)
        
        # Calculate error for learning (distance to target)
        error = distance_to_target
        
        # Update weights based on error
        self.update_weights(features, error)
        
        # Update previous error
        self.previous_error = error
        self.cumulative_error += abs(error)
        
        # Log control information
        self.get_logger().info(
            f'Linear: {linear_vel:.3f}, Angular: {angular_vel:.3f}, '
            f'Dist to target: {distance_to_target:.2f}, '
            f'Cumulative error: {self.cumulative_error:.2f}'
        )

def main(args=None):
    rclpy.init(args=args)
    ai_controller = AIController()
    
    try:
        rclpy.spin(ai_controller)
    except KeyboardInterrupt:
        ai_controller.get_logger().info("AI Controller interrupted by user")
    finally:
        ai_controller.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
```

### Step 3: Create a Training Node

Create `ml_robot_controller/ml_robot_controller/training_node.py`:

```python
import rclpy
from rclpy.node import Node
import numpy as np
import pickle
from std_msgs.msg import String

class TrainingNode(Node):
    def __init__(self):
        super().__init__('training_node')
        
        # Publisher for training status
        self.status_publisher = self.create_publisher(String, 'training_status', 10)
        
        # Timer to run training process
        self.timer = self.create_timer(5.0, self.training_step)
        
        # Training variables
        self.episode_count = 0
        self.reward_history = []
        
        self.get_logger().info("Training Node initialized")

    def training_step(self):
        """Run a training step and update model"""
        # In a real system, this would run actual training
        # For this exercise, we'll simulate training with random updates
        
        # Simulate some training process
        reward = np.random.normal(0.0, 1.0)  # Random reward
        self.reward_history.append(reward)
        
        # Keep only last 100 rewards to calculate average
        if len(self.reward_history) > 100:
            self.reward_history = self.reward_history[-100:]
        
        avg_reward = np.mean(self.reward_history) if self.reward_history else 0.0
        
        # Log training progress
        self.get_logger().info(
            f'Training Episode: {self.episode_count}, '
            f'Avg Reward: {avg_reward:.3f}, '
            f'Reward: {reward:.3f}'
        )
        
        # Publish training status
        status_msg = String()
        status_msg.data = f"Episode: {self.episode_count}, Avg Reward: {avg_reward:.3f}"
        self.status_publisher.publish(status_msg)
        
        # Increment episode counter
        self.episode_count += 1

def main(args=None):
    rclpy.init(args=args)
    training_node = TrainingNode()
    
    try:
        rclpy.spin(training_node)
    except KeyboardInterrupt:
        training_node.get_logger().info("Training Node interrupted by user")
    finally:
        training_node.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
```

### Step 4: Create a Launch File

Create the launch directory and file:

```bash
mkdir -p ~/physical_ai_ws/src/ml_robot_controller/launch
```

Create `ml_robot_controller/launch/ai_controller.launch.py`:

```python
from launch import LaunchDescription
from launch_ros.actions import Node

def generate_launch_description():
    return LaunchDescription([
        Node(
            package='ml_robot_controller',
            executable='ai_controller',
            name='ai_controller',
            output='screen',
            parameters=[
                {'use_sim_time': False}
            ]
        ),
        Node(
            package='ml_robot_controller',
            executable='training_node',
            name='training_node',
            output='screen'
        )
    ])
```

### Step 5: Update setup.py

Update the package's setup.py:

```python
import os
from glob import glob
from setuptools import setup

package_name = 'ml_robot_controller'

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
    description='AI/ML integration exercise for Module 1',
    license='Apache License 2.0',
    tests_require=['pytest'],
    entry_points={
        'console_scripts': [
            'ai_controller = ml_robot_controller.ai_controller:main',
            'training_node = ml_robot_controller.training_node:main',
        ],
    },
)
```

### Step 6: Create a Simple Simulation Node

For testing purposes, create a simple simulation node that publishes mock sensor data:

Create `ml_robot_controller/ml_robot_controller/mock_sensors.py`:

```python
import rclpy
from rclpy.node import Node
import numpy as np
from sensor_msgs.msg import LaserScan
from geometry_msgs.msg import Twist
from nav_msgs.msg import Odometry
from geometry_msgs.msg import Point, Pose, Quaternion
from std_msgs.msg import Header

class MockSensors(Node):
    def __init__(self):
        super().__init__('mock_sensors')
        
        # Publishers
        self.scan_publisher = self.create_publisher(LaserScan, 'scan', 10)
        self.odom_publisher = self.create_publisher(Odometry, 'odom', 10)
        
        # Subscriber for commands
        self.cmd_subscriber = self.create_subscription(
            Twist, 'cmd_vel', self.cmd_callback, 10)
        
        # Timer to publish sensor data
        self.timer = self.create_timer(0.1, self.publish_sensor_data)
        
        # Robot state
        self.position = np.array([0.0, 0.0])
        self.orientation = 0.0  # Heading in radians
        self.linear_vel = 0.0
        self.angular_vel = 0.0
        
        self.get_logger().info("Mock Sensors initialized")

    def cmd_callback(self, msg):
        """Handle incoming velocity commands"""
        self.linear_vel = msg.linear.x
        self.angular_vel = msg.angular.z

    def publish_sensor_data(self):
        """Publish mock sensor data"""
        # Update robot position based on commanded velocities
        dt = 0.1  # Time step
        self.position[0] += self.linear_vel * np.cos(self.orientation) * dt
        self.position[1] += self.linear_vel * np.sin(self.orientation) * dt
        self.orientation += self.angular_vel * dt
        
        # Normalize orientation to [-pi, pi]
        if self.orientation > np.pi:
            self.orientation -= 2 * np.pi
        elif self.orientation < -np.pi:
            self.orientation += 2 * np.pi
        
        # Publish laser scan with artificial obstacles
        self.publish_laser_scan()
        
        # Publish odometry
        self.publish_odometry()

    def publish_laser_scan(self):
        """Publish mock laser scan data"""
        scan_msg = LaserScan()
        scan_msg.header = Header()
        scan_msg.header.stamp = self.get_clock().now().to_msg()
        scan_msg.header.frame_id = 'laser_frame'
        
        # Set scan parameters
        scan_msg.angle_min = -np.pi / 2
        scan_msg.angle_max = np.pi / 2
        scan_msg.angle_increment = np.pi / 180  # 1 degree increments
        scan_msg.time_increment = 0.0
        scan_msg.scan_time = 0.1
        scan_msg.range_min = 0.1
        scan_msg.range_max = 5.0
        
        # Create ranges array (181 points for 180 degrees)
        num_ranges = int((scan_msg.angle_max - scan_msg.angle_min) / scan_msg.angle_increment) + 1
        ranges = np.full(num_ranges, 3.0)  # Default range of 3m
        
        # Add some artificial obstacles (for testing navigation)
        # Put an obstacle straight ahead if close to target
        target_pos = np.array([5.0, 5.0])
        dist_to_target = np.linalg.norm(self.position - target_pos)
        
        if dist_to_target < 1.5:
            # Add obstacles near target to make navigation interesting
            center_idx = len(ranges) // 2
            ranges[max(0, center_idx-5):center_idx+5] = 0.5
        
        scan_msg.ranges = ranges.tolist()
        self.scan_publisher.publish(scan_msg)

    def publish_odometry(self):
        """Publish mock odometry data"""
        odom_msg = Odometry()
        odom_msg.header = Header()
        odom_msg.header.stamp = self.get_clock().now().to_msg()
        odom_msg.header.frame_id = 'odom'
        odom_msg.child_frame_id = 'base_link'
        
        # Set position
        odom_msg.pose.pose.position = Point(x=self.position[0], y=self.position[1], z=0.0)
        # Convert orientation (2D) to quaternion
        cos_half_theta = np.cos(self.orientation / 2.0)
        sin_half_theta = np.sin(self.orientation / 2.0)
        odom_msg.pose.pose.orientation = Quaternion(
            x=0.0, y=0.0, z=sin_half_theta, w=cos_half_theta
        )
        
        # Set velocities
        odom_msg.twist.twist.linear.x = self.linear_vel
        odom_msg.twist.twist.angular.z = self.angular_vel
        
        self.odom_publisher.publish(odom_msg)

def main(args=None):
    rclpy.init(args=args)
    mock_sensors = MockSensors()
    
    try:
        rclpy.spin(mock_sensors)
    except KeyboardInterrupt:
        mock_sensors.get_logger().info("Mock Sensors interrupted by user")
    finally:
        mock_sensors.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
```

Update setup.py to include the mock sensors:

```python
entry_points={
    'console_scripts': [
        'ai_controller = ml_robot_controller.ai_controller:main',
        'training_node = ml_robot_controller.training_node:main',
        'mock_sensors = ml_robot_controller.mock_sensors:main',
    ],
},
```

### Step 7: Create Complete Launch File

Create `ml_robot_controller/launch/complete_system.launch.py`:

```python
from launch import LaunchDescription
from launch_ros.actions import Node

def generate_launch_description():
    return LaunchDescription([
        # Mock sensors to simulate robot environment
        Node(
            package='ml_robot_controller',
            executable='mock_sensors',
            name='mock_sensors',
            output='screen'
        ),
        # AI controller node
        Node(
            package='ml_robot_controller',
            executable='ai_controller',
            name='ai_controller',
            output='screen',
            parameters=[
                {'use_sim_time': False}
            ]
        ),
        # Training node
        Node(
            package='ml_robot_controller',
            executable='training_node',
            name='training_node',
            output='screen'
        )
    ])
```

### Step 8: Build and Run

1. Build the package:

```bash
cd ~/physical_ai_ws
colcon build --packages-select ml_robot_controller
source install/setup.bash
```

2. Run the complete system:

```bash
ros2 launch ml_robot_controller complete_system.launch.py
```

## Exercise Questions

1. Explain the AI algorithm used in the controller. How does it make decisions?
2. How does the learning component work? What is being learned?
3. What are the limitations of the AI system implemented?
4. How would you improve the obstacle avoidance behavior?
5. What additional sensors would you add to improve performance?

## Assessment Criteria

- Correctly implements ROS 2 communication patterns with rclpy
- Successfully integrates AI/ML algorithms with robot control
- Demonstrates basic learning or adaptation
- Code is well-structured and documented
- System runs without errors

## Bonus Tasks

1. Implement a more sophisticated AI algorithm (e.g., Q-learning, neural network)
2. Add image processing to the system using camera data
3. Create a more realistic simulation environment
4. Implement model persistence to save and load trained models

## Submission

Submit your complete package with:
- All source code files for the AI controller
- Launch files to run the complete system
- README with explanations of your AI approach
- Answers to the exercise questions
- Any additional documentation for your implementation

This exercise demonstrates your ability to integrate AI/ML with ROS 2 systems, which is a foundational skill for the more advanced modules in the curriculum.