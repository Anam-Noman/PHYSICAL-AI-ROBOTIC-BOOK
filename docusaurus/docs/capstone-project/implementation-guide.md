---
title: Capstone Project Implementation Guide
sidebar_position: 2
---

# Capstone Project Implementation Guide

## Overview

This guide provides step-by-step instructions for implementing the Autonomous Humanoid Capstone Project. It builds upon all previous modules to create an integrated system that responds to voice commands, navigates environments, and performs tasks autonomously.

## Prerequisites

Before starting the capstone project implementation, ensure you have:

1. Completed all curriculum modules (1-4)
2. Working ROS 2 Humble installation
3. Gazebo simulation environment
4. NVIDIA Isaac ROS packages (if using AI features)
5. All code from previous modules
6. Basic understanding of system integration

## Project Structure

Create the following directory structure for the capstone project:

```bash
ros-workspaces/capstone_project/
├── src/
│   ├── capstone_system.cpp          # Main integration node
│   ├── system_validator.cpp         # Validation and safety checks
│   └── safety_validator.cpp         # Safety-specific checks
├── launch/
│   ├── complete_system.launch.py    # Launch all modules
│   └── simulation.launch.py         # Launch with simulation
├── config/
│   ├── system_params.yaml           # System-wide parameters
│   └── safety_limits.yaml           # Safety parameters
├── scripts/
│   ├── demo_script.py               # Demonstration script
│   └── evaluation_tools.py          # Evaluation utilities
└── CMakeLists.txt
```

## Step 1: System Integration Framework

Create the main integration node that combines all modules:

```cpp
// ros-workspaces/capstone_project/src/capstone_system.cpp
#include <rclcpp/rclcpp.hpp>
#include <std_msgs/msg/string.hpp>
#include <geometry_msgs/msg/pose_stamped.hpp>
#include <sensor_msgs/msg/laser_scan.hpp>
#include <nav_msgs/msg/odometry.hpp>
#include <std_srvs/srv/empty.hpp>
#include <memory>
#include <vector>
#include <string>

class CapstoneSystem : public rclcpp::Node
{
public:
    CapstoneSystem() : Node("capstone_system")
    {
        // Publishers
        command_publisher_ = this->create_publisher<std_msgs::msg::String>(
            "processed_command", 10);
        status_publisher_ = this->create_publisher<std_msgs::msg::String>(
            "system_status", 10);
            
        // Subscribers
        voice_command_sub_ = this->create_subscription<std_msgs::msg::String>(
            "validated_command", 10,
            std::bind(&CapstoneSystem::voiceCommandCallback, this, std::placeholders::_1));
            
        sensor_fusion_sub_ = this->create_subscription<sensor_msgs::msg::LaserScan>(
            "sensors/fused_scan", 10,
            std::bind(&CapstoneSystem::sensorCallback, this, std::placeholders::_1));
            
        odometry_sub_ = this->create_subscription<nav_msgs::msg::Odometry>(
            "odom", 10,
            std::bind(&CapstoneSystem::odometryCallback, this, std::placeholders::_1));
            
        // Initialize system components
        initializeModules();
        
        // Start system status timer
        status_timer_ = this->create_wall_timer(
            std::chrono::seconds(1),
            std::bind(&CapstoneSystem::publishStatus, this));
            
        RCLCPP_INFO(this->get_logger(), "Capstone System initialized");
    }

private:
    // Publishers
    rclcpp::Publisher<std_msgs::msg::String>::SharedPtr command_publisher_;
    rclcpp::Publisher<std_msgs::msg::String>::SharedPtr status_publisher_;
    
    // Subscribers
    rclcpp::Subscription<std_msgs::msg::String>::SharedPtr voice_command_sub_;
    rclcpp::Subscription<sensor_msgs::msg::LaserScan>::SharedPtr sensor_fusion_sub_;
    rclcpp::Subscription<nav_msgs::msg::Odometry>::SharedPtr odometry_sub_;
    
    // Timers
    rclcpp::TimerBase::SharedPtr status_timer_;
    
    // System state
    bool modules_initialized_ = false;
    bool system_safe_ = true;
    rclcpp::Time last_command_time_;
    std::string current_status_ = "IDLE";
    geometry_msgs::msg::Pose current_pose_;
    sensor_msgs::msg::LaserScan::SharedPtr last_scan_;
    
    void initializeModules()
    {
        // Initialize components from all modules
        initializeROSModule();
        initializeSimulationModule();
        initializeAIPerceptionModule();
        initializeVLAModule();
        
        modules_initialized_ = true;
        current_status_ = "READY";
    }
    
    void initializeROSModule()
    {
        // Initialize ROS 2 communication from Module 1
        RCLCPP_INFO(this->get_logger(), "Initializing ROS 2 Module components");
        // Add specific initializations from Module 1
    }
    
    void initializeSimulationModule()
    {
        // Initialize simulation interface from Module 2
        RCLCPP_INFO(this->get_logger(), "Initializing Simulation Module components");
        // Add specific initializations from Module 2
    }
    
    void initializeAIPerceptionModule()
    {
        // Initialize AI perception from Module 3
        RCLCPP_INFO(this->get_logger(), "Initializing AI Perception Module components");
        // Add specific initializations from Module 3
    }
    
    void initializeVLAModule()
    {
        // Initialize VLA system from Module 4
        RCLCPP_INFO(this->get_logger(), "Initializing VLA Module components");
        // Add specific initializations from Module 4
    }
    
    void voiceCommandCallback(const std_msgs::msg::String::SharedPtr msg)
    {
        if (!system_safe_) {
            RCLCPP_WARN(this->get_logger(), "System unsafe, ignoring command");
            return;
        }
        
        RCLCPP_INFO(this->get_logger(), "Processing voice command: %s", msg->data.c_str());
        
        // Process the command through cognitive planning
        processCommand(msg->data);
        
        last_command_time_ = this->now();
        current_status_ = "PROCESSING_COMMAND";
    }
    
    void sensorCallback(const sensor_msgs::msg::LaserScan::SharedPtr msg)
    {
        // Store the latest sensor data
        last_scan_ = msg;
        
        // Update environment awareness
        updateEnvironmentModel();
        
        // Check if current action is safe
        if (current_status_ == "EXECUTING") {
            validateExecutionSafety();
        }
    }
    
    void odometryCallback(const nav_msgs::msg::Odometry::SharedPtr msg)
    {
        // Update current pose
        current_pose_ = msg->pose.pose;
        
        // Update navigation state
        updateNavigationState();
    }
    
    void processCommand(const std::string& command)
    {
        // In a complete implementation, this would:
        // 1. Parse the command using NLP
        // 2. Generate an action plan using cognitive planning
        // 3. Validate the plan against current environment
        // 4. Execute the plan with safety monitoring
        
        RCLCPP_INFO(this->get_logger(), "Processing command: %s", command.c_str());
        
        // For this example, we'll simulate processing
        simulateCommandExecution(command);
    }
    
    void simulateCommandExecution(const std::string& command)
    {
        // Simulate executing a command
        // In a real implementation, this would call the actual system components
        
        std::string action;
        if (command.find("go to") != std::string::npos) {
            action = "NAVIGATE";
        } else if (command.find("pick up") != std::string::npos) {
            action = "MANIPULATE";
        } else {
            action = "RESPOND";
        }
        
        RCLCPP_INFO(this->get_logger(), "Simulated execution of action: %s", action.c_str());
        
        // Publish the action for other components to handle
        auto action_msg = std_msgs::msg::String();
        action_msg.data = action;
        command_publisher_->publish(action_msg);
        
        current_status_ = "EXECUTING";
    }
    
    void updateEnvironmentModel()
    {
        // Update internal representation of the environment
        // Use sensor data to update maps, detect obstacles, etc.
    }
    
    void updateNavigationState()
    {
        // Update navigation system with current pose
    }
    
    void validateExecutionSafety()
    {
        // Check if current execution is safe based on sensor data
        // Stop if critical safety violations detected
    }
    
    void publishStatus()
    {
        auto status_msg = std_msgs::msg::String();
        status_msg.data = "Status: " + current_status_ + 
                         ", ModulesInitialized: " + std::to_string(modules_initialized_) +
                         ", SystemSafe: " + std::to_string(system_safe_);
        status_publisher_->publish(status_msg);
    }
};

int main(int argc, char * argv[])
{
    rclcpp::init(argc, argv);
    rclcpp::spin(std::make_shared<CapstoneSystem>());
    rclcpp::shutdown();
    return 0;
}
```

## Step 2: Safety Validation System

Create the safety validation system:

```cpp
// ros-workspaces/capstone_project/src/safety_validator.cpp
#include <rclcpp/rclcpp.hpp>
#include <std_msgs/msg/string.hpp>
#include <sensor_msgs/msg/laser_scan.hpp>
#include <geometry_msgs/msg/twist.hpp>
#include <std_srvs/srv/set_bool.hpp>
#include <cmath>
#include <vector>

class SafetyValidator : public rclcpp::Node
{
public:
    SafetyValidator() : Node("safety_validator")
    {
        // Publishers
        emergency_stop_pub_ = this->create_publisher<geometry_msgs::msg::Twist>(
            "cmd_vel_emergency", 10);
        safety_status_pub_ = this->create_publisher<std_msgs::msg::String>(
            "safety_status", 10);
            
        // Subscribers
        sensor_sub_ = this->create_subscription<sensor_msgs::msg::LaserScan>(
            "scan", 10,
            std::bind(&SafetyValidator::sensorCallback, this, std::placeholders::_1));
            
        // Service to enable/disable safety system
        safety_control_srv_ = this->create_service<std_srvs::srv::SetBool>(
            "control_safety_system",
            std::bind(&SafetyValidator::controlSafetyCallback, this, 
                     std::placeholders::_1, std::placeholders::_2));
        
        // Load safety parameters
        this->declare_parameter("safety_distance_threshold", 0.5);
        this->declare_parameter("safety_enabled", true);
        
        safety_distance_threshold_ = this->get_parameter("safety_distance_threshold").as_double();
        safety_enabled_ = this->get_parameter("safety_enabled").as_bool();
        
        RCLCPP_INFO(this->get_logger(), "Safety Validator initialized");
    }

private:
    rclcpp::Publisher<geometry_msgs::msg::Twist>::SharedPtr emergency_stop_pub_;
    rclcpp::Publisher<std_msgs::msg::String>::SharedPtr safety_status_pub_;
    rclcpp::Subscription<sensor_msgs::msg::LaserScan>::SharedPtr sensor_sub_;
    rclcpp::Service<std_srvs::srv::SetBool>::SharedPtr safety_control_srv_;
    
    double safety_distance_threshold_;
    bool safety_enabled_;
    bool emergency_active_ = false;
    
    void sensorCallback(const sensor_msgs::msg::LaserScan::SharedPtr msg)
    {
        if (!safety_enabled_) return;
        
        // Check for obstacles within safety threshold
        bool obstacle_detected = false;
        double min_distance = std::numeric_limits<double>::max();
        
        for (const auto& range : msg->ranges) {
            if (std::isfinite(range) && range < min_distance) {
                min_distance = range;
            }
        }
        
        if (min_distance < safety_distance_threshold_) {
            if (!emergency_active_) {
                RCLCPP_WARN(this->get_logger(), "OBSTACLE DETECTED! Activating emergency stop!");
                activateEmergencyStop();
            }
            obstacle_detected = true;
        } else if (emergency_active_ && min_distance > safety_distance_threshold_ * 1.5) {
            RCLCPP_INFO(this->get_logger(), "Path clear, deactivating emergency stop");
            deactivateEmergencyStop();
        }
        
        // Publish safety status
        auto status_msg = std_msgs::msg::String();
        status_msg.data = "SAFE:" + std::to_string(!obstacle_detected) + 
                         ",MIN_DIST:" + std::to_string(min_distance);
        safety_status_pub_->publish(status_msg);
    }
    
    void activateEmergencyStop()
    {
        // Publish zero velocity to stop robot
        auto stop_msg = geometry_msgs::msg::Twist();
        stop_msg.linear.x = 0.0;
        stop_msg.linear.y = 0.0;
        stop_msg.linear.z = 0.0;
        stop_msg.angular.x = 0.0;
        stop_msg.angular.y = 0.0;
        stop_msg.angular.z = 0.0;
        
        emergency_stop_pub_->publish(stop_msg);
        emergency_active_ = true;
    }
    
    void deactivateEmergencyStop()
    {
        // In a real system, this might enable normal control
        emergency_active_ = false;
    }
    
    void controlSafetyCallback(
        const std::shared_ptr<std_srvs::srv::SetBool::Request> request,
        std::shared_ptr<std_srvs::srv::SetBool::Response> response)
    {
        safety_enabled_ = request->data;
        response->success = true;
        response->message = safety_enabled_ ? "Safety system enabled" : "Safety system disabled";
        
        RCLCPP_INFO(this->get_logger(), "%s", response->message.c_str());
    }
};

int main(int argc, char * argv[])
{
    rclcpp::init(argc, argv);
    rclcpp::spin(std::make_shared<SafetyValidator>());
    rclcpp::shutdown();
    return 0;
}

## Step 3: Launch Files

Create the launch file for the complete system:

```python
# ros-workspaces/capstone_project/launch/complete_system.launch.py
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, IncludeLaunchDescription
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch.substitutions import LaunchConfiguration, PathJoinSubstitution
from launch_ros.actions import Node
from launch_ros.substitutions import FindPackageShare
import os

def generate_launch_description():
    # Launch arguments
    use_sim_time = LaunchConfiguration('use_sim_time', default='false')
    robot_model = LaunchConfiguration('robot_model', default='humanoid_model')

    # Paths
    pkg_capstone_project = FindPackageShare('capstone_project')
    pkg_ros_workspaces = FindPackageShare('ros_workspaces')

    return LaunchDescription([
        # Declare launch arguments
        DeclareLaunchArgument(
            'use_sim_time',
            default_value='false',
            description='Use simulation (Gazebo) clock if true'
        ),
        DeclareLaunchArgument(
            'robot_model',
            default_value='humanoid_model',
            description='Robot model to use'
        ),

        # Main capstone system node
        Node(
            package='capstone_project',
            executable='capstone_system',
            name='capstone_system',
            output='screen',
            parameters=[
                {'use_sim_time': use_sim_time}
            ]
        ),

        # Safety validator node
        Node(
            package='capstone_project',
            executable='safety_validator',
            name='safety_validator',
            output='screen',
            parameters=[
                {'use_sim_time': use_sim_time},
                {'safety_distance_threshold': 0.5},
                {'safety_enabled': True}
            ]
        ),

        # System validator node
        Node(
            package='capstone_project',
            executable='system_validator',
            name='system_validator',
            output='screen',
            parameters=[
                {'use_sim_time': use_sim_time}
            ]
        ),

        # Include Module 1 components (ROS 2 basics)
        IncludeLaunchDescription(
            PythonLaunchDescriptionSource([
                PathJoinSubstitution([
                    FindPackageShare('robot_nervous_system_examples'),
                    'launch',
                    'pubsub_demo.launch.py'
                ])
            ]),
            launch_arguments={
                'use_sim_time': use_sim_time
            }.items()
        ),

        # Include Module 2 components (Simulation)
        IncludeLaunchDescription(
            PythonLaunchDescriptionSource([
                PathJoinSubstitution([
                    FindPackageShare('digital_twin_examples'),
                    'launch',
                    'gazebo_simulation.launch.py'
                ])
            ]),
            launch_arguments={
                'use_sim_time': use_sim_time
            }.items()
        ),

        # Include Module 3 components (AI Perception)
        IncludeLaunchDescription(
            PythonLaunchDescriptionSource([
                PathJoinSubstitution([
                    FindPackageShare('ai_brain_examples'),
                    'launch',
                    'perception_pipeline.launch.py'
                ])
            ]),
            launch_arguments={
                'use_sim_time': use_sim_time
            }.items()
        ),

        # Include Module 4 components (VLA)
        IncludeLaunchDescription(
            PythonLaunchDescriptionSource([
                PathJoinSubstitution([
                    FindPackageShare('vla_examples'),
                    'launch',
                    'vla_pipeline.launch.py'
                ])
            ]),
            launch_arguments={
                'use_sim_time': use_sim_time
            }.items()
        )
    ])
```

## Step 4: Configuration Files

Create the system parameters configuration:

```yaml
# ros-workspaces/capstone_project/config/system_params.yaml
capstone_system:
  ros__parameters:
    # System behavior
    execution_timeout: 30.0  # seconds
    command_queue_size: 5
    state_update_rate: 10.0  # Hz

    # Integration parameters
    module_integration_timeout: 5.0
    inter_module_retry_count: 3
    inter_module_retry_delay: 0.5

    # Voice command processing
    voice_command_timeout: 10.0
    command_processing_delay: 0.5

    # Navigation parameters
    navigation_timeout: 20.0
    navigation_retry_attempts: 3
    min_navigation_speed: 0.1
    max_navigation_speed: 0.5

    # Safety parameters
    safety_check_rate: 10.0  # Hz
    emergency_stop_delay: 0.1  # seconds
    safe_distance_buffer: 0.3  # meters

safety_validator:
  ros__parameters:
    # Safety parameters
    safety_distance_threshold: 0.5  # meters
    safety_enabled: true
    emergency_stop_enabled: true
    collision_prediction_horizon: 1.0  # seconds
    min_safe_velocity: 0.05  # m/s
    safety_check_rate: 20.0  # Hz
```

## Step 5: Demo Script

Create a demonstration script to showcase your system:

```python
# ros-workspaces/capstone_project/scripts/demo_script.py
#!/usr/bin/env python3

import rclpy
from rclpy.node import Node
from std_msgs.msg import String
from geometry_msgs.msg import Twist
import time
import sys


class DemoScript(Node):
    def __init__(self):
        super().__init__('demo_script')

        # Publisher for voice commands (simulated)
        self.voice_pub = self.create_publisher(String, 'simulated_voice_input', 10)

        # Publisher for emergency stop if needed
        self.emergency_pub = self.create_publisher(Twist, 'cmd_vel_emergency', 10)

        self.get_logger().info("Demo script initialized")

    def run_demo(self):
        """Run the complete demo sequence"""
        self.get_logger().info("Starting capstone project demo")

        # Wait a bit to ensure all systems are up
        time.sleep(3.0)

        # Demo sequence
        self.get_logger().info("Demo: Simple movement command")
        self.send_voice_command("move forward slowly")
        time.sleep(5.0)

        self.get_logger().info("Demo: Navigation command")
        self.send_voice_command("go to the kitchen")
        time.sleep(10.0)

        self.get_logger().info("Demo: Complex task")
        self.send_voice_command("go to the living room and wait there")
        time.sleep(10.0)

        self.get_logger().info("Demo: Another command")
        self.send_voice_command("turn around and come back")
        time.sleep(10.0)

        self.get_logger().info("Demo sequence completed")

    def send_voice_command(self, command):
        """Send a simulated voice command"""
        msg = String()
        msg.data = command
        self.voice_pub.publish(msg)
        self.get_logger().info(f"Sent voice command: {command}")


def main(args=None):
    rclpy.init(args=args)
    demo = DemoScript()

    try:
        demo.run_demo()
    except KeyboardInterrupt:
        demo.get_logger().info("Demo interrupted by user")
    finally:
        demo.destroy_node()
        rclpy.shutdown()


if __name__ == '__main__':
    main()
```

## Step 6: CMakeLists.txt for the Capstone Package

```cmake
cmake_minimum_required(VERSION 3.8)
project(capstone_project)

if(CMAKE_COMPILER_IS_GNUCXX OR CMAKE_CXX_COMPILER_ID MATCHES "Clang")
  add_compile_options(-Wall -Wextra -Wpedantic)
endif()

# find dependencies
find_package(ament_cmake REQUIRED)
find_package(rclcpp REQUIRED)
find_package(std_msgs REQUIRED)
find_package(geometry_msgs REQUIRED)
find_package(sensor_msgs REQUIRED)
find_package(nav_msgs REQUIRED)
find_package(std_srvs REQUIRED)

# Capstone system node
add_executable(capstone_system src/capstone_system.cpp)
ament_target_dependencies(capstone_system
  rclcpp std_msgs geometry_msgs sensor_msgs nav_msgs std_srvs)

# Safety validator node
add_executable(safety_validator src/safety_validator.cpp)
ament_target_dependencies(safety_validator
  rclcpp std_msgs geometry_msgs sensor_msgs std_srvs)

# System validator node (basic skeleton)
add_executable(system_validator src/system_validator.cpp)
ament_target_dependencies(system_validator
  rclcpp std_msgs)

# Install executables
install(TARGETS
  capstone_system
  safety_validator
  system_validator
  DESTINATION lib/${PROJECT_NAME})

# Install launch files
install(DIRECTORY
  launch
  DESTINATION share/${PROJECT_NAME}/
)

# Install config files
install(DIRECTORY
  config
  DESTINATION share/${PROJECT_NAME}/
)

# Install scripts
install(PROGRAMS
  scripts/demo_script.py
  scripts/evaluation_tools.py
  DESTINATION lib/${PROJECT_NAME}
)

if(BUILD_TESTING)
  find_package(ament_lint_auto REQUIRED)
  set(ament_cmake_copyright_FOUND TRUE)
  set(ament_cmake_flake8_FOUND TRUE)
  set(ament_cmake_pep257_FOUND TRUE)
  ament_lint_auto_find_test_dependencies()
endif()

ament_package()
```

## Step 7: Package.xml for the Capstone Package

```xml
<?xml version="1.0"?>
<?xml-model href="http://download.ros.org/schema/package_format3.xsd" schematypens="http://www.w3.org/2001/XMLSchema"?>
<package format="3">
  <name>capstone_project</name>
  <version>0.0.0</version>
  <description>Capstone project for autonomous humanoid robot</description>
  <maintainer email="student@physical-ai.org">Student</maintainer>
  <license>Apache License 2.0</license>

  <buildtool_depend>ament_cmake</buildtool_depend>

  <depend>rclcpp</depend>
  <depend>std_msgs</depend>
  <depend>geometry_msgs</depend>
  <depend>sensor_msgs</depend>
  <depend>nav_msgs</depend>
  <depend>std_srvs</depend>

  <test_depend>ament_lint_auto</test_depend>
  <test_depend>ament_lint_common</test_depend>

  <export>
    <build_type>ament_cmake</build_type>
  </export>
</package>
```

## Step 8: Build and Test Instructions

1. **Create the package structure:**
   ```bash
   mkdir -p ros-workspaces/capstone_project/src
   cd ros-workspaces/capstone_project
   ```

2. **Create CMakeLists.txt and package.xml** using the templates above

3. **Copy all source files** to the `src` directory

4. **Create launch, config, and scripts directories** with appropriate files

5. **Build the project:**
   ```bash
   cd ~/physical_ai_ws
   colcon build --packages-select capstone_project
   source install/setup.bash
   ```

6. **Run the complete system:**
   ```bash
   ros2 launch capstone_project complete_system.launch.py
   ```

## Step 9: Integration Testing

Before demonstrating your complete system, run through these tests:

1. **Unit Tests**: Test each module separately
2. **Integration Tests**: Test module-to-module communication
3. **System Tests**: Test the complete system
4. **Safety Tests**: Verify safety mechanisms function properly
5. **Performance Tests**: Ensure system runs in real-time

## Troubleshooting Common Issues

1. **Communication failures between modules**:
   - Check topic names and message types
   - Verify all nodes are on the same ROS domain
   - Use `ros2 topic list` and `ros2 node list` to verify connections

2. **Timing issues**:
   - Ensure proper initialization order
   - Add appropriate delays where needed
   - Use latching for critical configuration topics

3. **Safety system activation**:
   - Verify safety thresholds are appropriate
   - Check sensor data quality
   - Ensure safety system doesn't interfere with normal operation

## Next Steps

1. Complete the implementation of all components
2. Integrate with your simulation environment
3. Test with various voice commands
4. Validate safety mechanisms
5. Prepare your demonstration

Remember that the capstone project is an opportunity to demonstrate your understanding of all curriculum modules. Focus on creating a system that showcases the integration of ROS 2, simulation, AI perception, and conversational robotics.