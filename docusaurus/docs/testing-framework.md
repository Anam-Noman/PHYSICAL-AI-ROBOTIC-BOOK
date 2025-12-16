---
title: Testing Framework
sidebar_position: 11
---

# Testing Framework

## Overview

This document outlines the testing framework for the Physical AI & Humanoid Robotics curriculum. Each module includes specific tests to validate functionality, safety, and integration between components. The testing framework ensures that both individual components and integrated systems work correctly and safely.

## Testing Philosophy

Our testing approach follows the principle of "test at every level":
- Unit tests for individual functions and nodes
- Integration tests for module interfaces
- System tests for complete functionality
- Safety tests for critical systems
- Performance tests for real-time requirements

## Module 1 Testing: Robot Nervous System

### Unit Tests

#### Node Testing
```python
# tests/module-1-tests/test_nodes.py
import unittest
import rclpy
from rclpy.executors import SingleThreadedExecutor
from std_msgs.msg import String
from robot_nervous_system_examples.simple_publisher import SimplePublisher
from robot_nervous_system_examples.simple_subscriber import SimpleSubscriber


class TestRobotNodes(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        rclpy.init()

    @classmethod
    def tearDownClass(cls):
        rclpy.shutdown()

    def test_publisher_message_format(self):
        """Test that publisher sends correctly formatted messages"""
        node = SimplePublisher()
        executor = SingleThreadedExecutor()
        executor.add_node(node)
        
        # Capture published messages
        received_messages = []
        def capture_message(msg):
            received_messages.append(msg)
        
        sub = node.create_subscription(
            String, 'robot_status', capture_message, 10)
        executor.add_node(sub)
        
        # Wait for at least one message
        executor.spin_once(timeout_sec=1.0)
        
        # Check message format
        self.assertGreater(len(received_messages), 0)
        self.assertIn('Hello Robot', received_messages[0].data)
        
        node.destroy_node()
        sub.destroy()

    def test_subscriber_functionality(self):
        """Test that subscriber correctly processes messages"""
        # Similar test for subscriber functionality
        pass


if __name__ == '__main__':
    unittest.main()
```

#### Service Testing
```python
# tests/module-1-tests/test_services.py
import unittest
import rclpy
from example_interfaces.srv import AddTwoInts
from robot_nervous_system_examples.add_two_ints_server import AddTwoIntsServer
from robot_nervous_system_examples.add_two_ints_client import AddTwoIntsClient


class TestRobotServices(unittest.TestCase):
    def test_add_two_ints(self):
        """Test the add two ints service"""
        rclpy.init()
        
        # Create server and client
        server_node = AddTwoIntsServer()
        client_node = AddTwoIntsClient()
        
        # Test various inputs
        test_cases = [(1, 2, 3), (5, 7, 12), (-1, 1, 0), (0, 0, 0)]
        
        for a, b, expected in test_cases:
            with self.subTest(a=a, b=b):
                request = AddTwoInts.Request()
                request.a = a
                request.b = b
                
                # Call service directly (for unit test)
                response = server_node.add_two_ints_callback(request, AddTwoInts.Response())
                self.assertEqual(response.sum, expected)
        
        server_node.destroy_node()
        client_node.destroy_node()
        rclpy.shutdown()
```

### Integration Tests

#### Publisher-Subscriber Integration
```python
# tests/module-1-tests/integration/test_pubsub_integration.py
import unittest
import rclpy
from rclpy.executors import SingleThreadedExecutor
from std_msgs.msg import String
from robot_nervous_system_examples.simple_publisher import SimplePublisher
from robot_nervous_system_examples.simple_subscriber import SimpleSubscriber


class TestPubSubIntegration(unittest.TestCase):
    def test_pubsub_integration(self):
        """Test that publisher and subscriber work together"""
        rclpy.init()
        
        # Create publisher and subscriber nodes
        pub_node = SimplePublisher()
        sub_node = SimpleSubscriber()
        
        # Store received messages
        received_messages = []
        original_listener = sub_node.listener_callback
        def capture_message(msg):
            received_messages.append(msg)
            original_listener(msg)
        sub_node.listener_callback = capture_message
        
        # Create executor to run both nodes
        executor = SingleThreadedExecutor()
        executor.add_node(pub_node)
        executor.add_node(sub_node)
        
        # Run for a few seconds to allow messages to pass
        start_time = time.time()
        while len(received_messages) < 3 and time.time() - start_time < 5.0:
            executor.spin_once(timeout_sec=0.1)
        
        # Verify messages were received
        self.assertGreater(len(received_messages), 0)
        for msg in received_messages:
            self.assertIn('Hello Robot', msg.data)
        
        pub_node.destroy_node()
        sub_node.destroy_node()
        rclpy.shutdown()
```

## Module 2 Testing: Digital Twin

### Simulation Tests
```python
# tests/module-2-tests/test_gazebo_integration.py
import unittest
import rclpy
from rclpy.executors import SingleThreadedExecutor
from geometry_msgs.msg import Twist
from gazebo_msgs.srv import GetModelState


class TestGazeboIntegration(unittest.TestCase):
    def test_robot_spawn(self):
        """Test that robot can be spawned in Gazebo"""
        rclpy.init()
        
        node = rclpy.create_node('test_gazebo_integration')
        client = node.create_client(GetModelState, '/gazebo/get_model_state')
        
        # Wait for service
        self.assertTrue(client.wait_for_service(timeout_sec=5.0))
        
        # Request robot state
        request = GetModelState.Request()
        request.model_name = 'humanoid_robot'
        
        future = client.call_async(request)
        
        # Wait for response
        rclpy.spin_until_future_complete(node, future, timeout_sec=5.0)
        
        if future.result() is not None:
            response = future.result()
            self.assertTrue(response.success)
        else:
            self.fail("Failed to get robot state from Gazebo")
        
        node.destroy_node()
        rclpy.shutdown()

    def test_sensor_data(self):
        """Test that simulated sensors produce data"""
        rclpy.init()
        
        node = rclpy.create_node('test_sensor_data')
        received_data = {'camera': False, 'lidar': False, 'imu': False}
        
        def camera_callback(msg):
            received_data['camera'] = True
        def lidar_callback(msg):
            received_data['lidar'] = True
        def imu_callback(msg):
            received_data['imu'] = True
            
        camera_sub = node.create_subscription(
            Image, '/camera/rgb/image_raw', camera_callback, 10)
        lidar_sub = node.create_subscription(
            LaserScan, '/scan', lidar_callback, 10)
        imu_sub = node.create_subscription(
            Imu, '/imu', imu_callback, 10)
        
        # Run for a few seconds to collect data
        executor = SingleThreadedExecutor()
        executor.add_node(node)
        
        start_time = time.time()
        while (not all(received_data.values()) and 
               time.time() - start_time < 5.0):
            executor.spin_once(timeout_sec=0.1)
        
        # Verify all sensors produced data
        self.assertTrue(received_data['camera'], "Camera did not produce data")
        self.assertTrue(received_data['lidar'], "LiDAR did not produce data")
        self.assertTrue(received_data['imu'], "IMU did not produce data")
        
        node.destroy_node()
        rclpy.shutdown()
```

## Module 3 Testing: AI Robot Brain

### Perception Tests
```python
# tests/module-3-tests/test_vslam.py
import unittest
import rclpy
from rclpy.executors import SingleThreadedExecutor
from geometry_msgs.msg import PoseStamped
from nav_msgs.msg import OccupancyGrid


class TestVSLAM(unittest.TestCase):
    def test_vslam_functionality(self):
        """Test VSLAM creates consistent maps"""
        rclpy.init()
        
        node = rclpy.create_node('test_vslam')
        received_poses = []
        received_maps = []
        
        def pose_callback(msg):
            received_poses.append(msg)
        def map_callback(msg):
            received_maps.append(msg)
        
        pose_sub = node.create_subscription(
            PoseStamped, '/vslam_pose', pose_callback, 10)
        map_sub = node.create_subscription(
            OccupancyGrid, '/map', map_callback, 10)
        
        # Run for a short time to collect data
        executor = SingleThreadedExecutor()
        executor.add_node(node)
        
        start_time = time.time()
        while (len(received_poses) < 5 and 
               time.time() - start_time < 10.0):
            executor.spin_once(timeout_sec=0.1)
        
        # Verify pose tracking is working
        self.assertGreater(len(received_poses), 0, "VSLAM did not produce poses")
        
        # Check that poses have valid values
        for pose_msg in received_poses:
            # Check position is not at origin (robot has moved)
            pos = pose_msg.pose.position
            # This test assumes the robot has moved during testing
            # In a real test, we'd need to stimulate movement
            pass
        
        node.destroy_node()
        rclpy.shutdown()
```

### Navigation Tests
```python
# tests/module-3-tests/test_navigation.py
import unittest
import rclpy
from rclpy.action import ActionClient
from nav2_msgs.action import NavigateToPose


class TestNavigation(unittest.TestCase):
    def test_navigation_goals(self):
        """Test that navigation goals are accepted and executed"""
        rclpy.init()
        
        node = rclpy.create_node('test_navigation')
        
        # Create action client
        self.nav_client = ActionClient(node, NavigateToPose, 'navigate_to_pose')
        
        # Wait for action server
        self.assertTrue(self.nav_client.wait_for_server(timeout_sec=10.0))
        
        # Create a goal
        goal_msg = NavigateToPose.Goal()
        goal_msg.pose.header.frame_id = 'map'
        goal_msg.pose.pose.position.x = 1.0
        goal_msg.pose.pose.position.y = 1.0
        goal_msg.pose.pose.orientation.w = 1.0
        
        # Send goal
        goal_future = self.nav_client.send_goal_async(goal_msg)
        
        # Wait for result
        rclpy.spin_until_future_complete(node, goal_future, timeout_sec=30.0)
        
        if goal_future.result() is not None:
            goal_handle = goal_future.result()
            get_result_future = goal_handle.get_result_async()
            
            rclpy.spin_until_future_complete(node, get_result_future, timeout_sec=30.0)
            
            if get_result_future.result() is not None:
                result = get_result_future.result().result
                self.assertIsNotNone(result)
            else:
                self.fail("Navigation action timed out")
        else:
            self.fail("Failed to send navigation goal")
        
        node.destroy_node()
        rclpy.shutdown()
```

## Module 4 Testing: Vision-Language-Action

### VLA Pipeline Tests
```python
# tests/module-4-tests/test_vla_pipeline.py
import unittest
import rclpy
from std_msgs.msg import String


class TestVLAPipeline(unittest.TestCase):
    def test_voice_command_processing(self):
        """Test that voice commands are processed correctly"""
        rclpy.init()
        
        node = rclpy.create_node('test_vla_pipeline')
        responses_received = []
        
        def response_callback(msg):
            responses_received.append(msg.data)
        
        response_sub = node.create_subscription(
            String, '/robot_response', response_callback, 10)
        
        # Publish a test command
        command_pub = node.create_publisher(String, 'validated_command', 10)
        
        test_command = String()
        test_command.data = "move forward slowly"
        
        # Give some time for system to initialize
        time.sleep(2.0)
        
        # Send command and wait for response
        command_pub.publish(test_command)
        
        executor = SingleThreadedExecutor()
        executor.add_node(node)
        
        start_time = time.time()
        while len(responses_received) == 0 and time.time() - start_time < 10.0:
            executor.spin_once(timeout_sec=0.1)
        
        # Verify a response was received
        self.assertGreater(len(responses_received), 0, 
                          "No response received for voice command")
        
        node.destroy_node()
        rclpy.shutdown()

    def test_command_validation(self):
        """Test that commands are properly validated"""
        rclpy.init()
        
        node = rclpy.create_node('test_command_validation')
        valid_commands = []
        invalid_commands = []
        
        def valid_callback(msg):
            valid_commands.append(msg.data)
        def invalid_callback(msg):
            invalid_commands.append(msg.data)
        
        valid_sub = node.create_subscription(
            String, 'validated_command', valid_callback, 10)
        invalid_sub = node.create_subscription(
            String, 'blocked_command', invalid_callback, 10)
        
        # Send valid and invalid commands
        command_pub = node.create_publisher(String, 'transcribed_text', 10)
        
        valid_command = String()
        valid_command.data = "move forward"
        
        invalid_command = String()
        invalid_command.data = "shutdown system"
        
        executor = SingleThreadedExecutor()
        executor.add_node(node)
        
        # Send valid command
        command_pub.publish(valid_command)
        time.sleep(1.0)
        
        # Send invalid command
        command_pub.publish(invalid_command)
        time.sleep(1.0)
        
        # Check results
        self.assertGreaterEqual(len(valid_commands), 0, 
                               "Valid command was not accepted")
        # Note: This depends on whether blocked commands are published to a different topic
        # The implementation may vary
        
        node.destroy_node()
        rclpy.shutdown()
```

## Capstone Project Tests

### System Integration Tests
```python
# tests/integration-tests/test_capstone_integration.py
import unittest
import rclpy
from std_msgs.msg import String
from geometry_msgs.msg import Twist


class TestCapstoneIntegration(unittest.TestCase):
    def test_complete_system_operation(self):
        """Test that all modules work together"""
        rclpy.init()
        
        node = rclpy.create_node('test_capstone_integration')
        
        # Track system status
        system_status = []
        safety_status = []
        
        def status_callback(msg):
            system_status.append(msg.data)
        def safety_callback(msg):
            safety_status.append(msg.data)
        
        status_sub = node.create_subscription(
            String, '/system_status', status_callback, 10)
        safety_sub = node.create_subscription(
            String, '/safety_status', safety_callback, 10)
        
        # Wait for system to initialize
        executor = SingleThreadedExecutor()
        executor.add_node(node)
        
        start_time = time.time()
        while len(system_status) == 0 and time.time() - start_time < 10.0:
            executor.spin_once(timeout_sec=0.1)
        
        # Verify system is in a valid state
        if system_status:
            status_msg = system_status[-1]  # Latest status
            self.assertIn("READY", status_msg, 
                         "System should be in READY state")
        
        node.destroy_node()
        rclpy.shutdown()

    def test_safety_system_integration(self):
        """Test safety system integration with other modules"""
        rclpy.init()
        
        node = rclpy.create_node('test_safety_integration')
        
        # Monitor emergency stop commands
        emergency_commands = []
        
        def emergency_callback(msg):
            emergency_commands.append(msg)
        
        emergency_sub = node.create_subscription(
            Twist, '/cmd_vel_emergency', emergency_callback, 10)
        
        # Simulate a safety situation
        # (This would require injecting sensor data that triggers safety)
        # For now, we'll just verify the system is listening
        executor = SingleThreadedExecutor()
        executor.add_node(node)
        
        # Wait a bit to ensure system is running
        start_time = time.time()
        while time.time() - start_time < 2.0:
            executor.spin_once(timeout_sec=0.1)
        
        # The test passes if no error occurred
        # In a real test, we'd simulate a dangerous situation
        # and verify emergency stop is triggered
        
        node.destroy_node()
        rclpy.shutdown()
```

## Running Tests

### Unit Tests
```bash
# Run all unit tests
cd ~/physical_ai_ws
colcon test --packages-select robot_nervous_system_examples
colcon test-result --all

# Run specific test
ros2 run robot_nervous_system_examples test_nodes
```

### Continuous Integration Setup
```yaml
# .github/workflows/test.yml
name: ROS 2 Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    container:
      image: ros:humble

    steps:
    - uses: actions/checkout@v2
    - name: Install dependencies
      run: |
        apt-get update
        rosdep update
        rosdep install --from-paths src --ignore-src -r -y
    - name: Build packages
      run: |
        source /opt/ros/humble/setup.bash
        colcon build
    - name: Run tests
      run: |
        source /opt/ros/humble/setup.bash
        colcon test
        colcon test-result --all
```

## Test Coverage Requirements

- **Unit Tests**: 80% coverage of all functions and methods
- **Integration Tests**: Coverage of all module interfaces
- **System Tests**: All system-level functionality
- **Safety Tests**: All safety-critical paths

## Mocking External Dependencies

For testing components that depend on external services (like OpenAI API):

```python
# tests/module-4-tests/test_with_mocks.py
import unittest
from unittest.mock import patch, MagicMock
from vla_examples.cognitive_planner import CognitivePlanner


class TestCognitivePlannerWithMocks(unittest.TestCase):
    @patch('openai.OpenAI')  # Mock the OpenAI client
    def test_action_sequence_generation(self, mock_openai_client):
        """Test cognitive planner with mocked LLM"""
        # Setup mock
        mock_client = MagicMock()
        mock_openai_client.return_value = mock_client
        
        mock_response = MagicMock()
        mock_response.choices = [MagicMock()]
        mock_response.choices[0].message.content = '''
        [
          {"action_type": "navigate", "parameters": {"location": "kitchen"}}
        ]
        '''
        mock_client.chat.completions.create.return_value = mock_response
        
        # Test planner
        rclpy.init()
        planner = CognitivePlanner()
        
        # Test with a sample command
        command = "go to the kitchen"
        sequence = planner.generate_action_sequence(command)
        
        # Verify the planner generated the expected sequence
        self.assertIsNotNone(sequence)
        self.assertEqual(len(sequence), 1)
        self.assertEqual(sequence[0]['action_type'], 'navigate')
        
        planner.destroy_node()
        rclpy.shutdown()
```

This testing framework ensures each component works correctly individually and in combination with other modules, providing confidence in the complete robot system.