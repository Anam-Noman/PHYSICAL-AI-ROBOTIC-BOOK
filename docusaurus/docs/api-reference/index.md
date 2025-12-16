---
title: API Reference
sidebar_position: 10
---

# API Reference

## Overview

This section provides comprehensive API documentation for all ROS packages developed in the Physical AI & Humanoid Robotics curriculum. Each module has specific packages with distinct APIs for robot control, simulation, AI perception, and conversational interfaces.

## Module 1: Robot Nervous System API

### robot_nervous_system_examples Package

#### Publisher Nodes
- **talker**: Publishes String messages to `/chatter` topic
- **listener**: Subscribes to `/chatter` topic and logs received messages
- **joint_state_publisher**: Publishes joint state information to `/joint_states`

#### Service Servers
- **add_two_ints_server**: Provides addition service at `/add_two_ints`
- **robot_control_service**: Controls robot movement with custom request/response

#### Action Servers
- **fibonacci_action_server**: Computes Fibonacci sequence as an action

## Module 2: Digital Twin API

### digital_twin_examples Package

#### Gazebo Plugins
```yaml
# Gazebo ROS Control Plugin
Plugin: libgazebo_ros2_control.so
Parameters:
  - parameters: Path to controller configuration
  - robot_namespace: Namespace for the robot
  - control_period: Control update period (default: 0.001s)
```

#### Simulation Interfaces
- **/gazebo/set_model_state**: Service to set model state in simulation
- **/gazebo/get_model_state**: Service to get model state in simulation
- **/gazebo/spawn_entity**: Service to spawn entities in simulation

#### Sensor Simulation
- **/camera/color/image_raw**: RGB camera image stream
- **/depth_to_laserscan/parameter_updates**: Depth to laser scan conversion
- **/imu_sensor/out**: IMU sensor data stream

## Module 3: AI Robot Brain API

### ai_brain_examples Package

#### Perception Nodes
- **vslam_node**: Visual SLAM implementation
  - Subscribes: `/camera/rgb/image_rect_color`, `/camera/depth/image_rect`
  - Publishes: `/camera_pose`, `/visual_map`
  - Parameters: `input_width`, `input_height`, `enable_gpu_acceleration`

#### Navigation Configuration
- **Nav2 Configuration**:
  - Global Planner: `nav2_navfn_planner/NavfnPlanner`
  - Local Planner: `nav2_regulated_pure_pursuit_controller/RegulatedPurePursuitController`
  - Costmap: `nav2_costmap_2d::Costmap2DROS`

#### Isaac ROS Integration
- **isaac_ros_visual_slam**
  - Input topics: `/camera_stereo_left/image_rect_color`, `/camera_stereo_right/image_rect_color`, `/imu/data`
  - Output topics: `/visual_slam/pose`, `/visual_slam/trajectory`
  - Parameters: `enable_fisheye`, `rectified_images`, `confidence_threshold`

## Module 4: Vision-Language-Action API

### vla_examples Package

#### Voice Processing Nodes
- **whisper_service**: Transcribes voice commands
  - Subscribes: `/audio_input` (AudioData)
  - Publishes: `/transcribed_text` (String)
  - Parameters: `whisper_model`, `energy_threshold`

- **voice_validator**: Validates voice commands
  - Subscribes: `/transcribed_text` (String)
  - Publishes: `/validated_command` (String), `/command_valid` (Bool)
  - Parameters: `allowed_commands`, `dangerous_keywords`

#### Cognitive Planning Nodes
- **cognitive_planner**: Translates commands to action sequences
  - Subscribes: `/validated_command` (String)
  - Publishes: `/action_sequence` (String)
  - Services: `/plan_request` (custom service)
  - Parameters: `llm_model`, `temperature`

#### VLA Pipeline
- **vla_pipeline**: Complete Vision-Language-Action system
  - Subscribes: `/validated_command`, `/camera/rgb/image_raw`, `/camera/rgb/camera_info`
  - Publishes: `/robot_response` (String)
  - Parameters: `max_tokens`, `response_timeout`

## Capstone Project API

### capstone_project Package

#### Main Integration Node
- **capstone_system**: Integrates all modules
  - Subscribes: `/validated_command`, `/sensors/fused_scan`, `/odom`
  - Publishes: `/processed_command`, `/system_status`
  - Parameters: `execution_timeout`, `command_queue_size`

#### Safety Validator
- **safety_validator**: Monitors system safety
  - Subscribes: `/scan` (LaserScan)
  - Publishes: `/cmd_vel_emergency`, `/safety_status`
  - Services: `/control_safety_system`
  - Parameters: `safety_distance_threshold`, `safety_enabled`

## Common Message Types

### Custom Messages
- **HumanoidJointState.msg**: Joint information for humanoid robots
  ```text
  string name
  float64 position
  float64 velocity
  float64 effort
  ```

### Standard Messages Used
- **sensor_msgs/JointState**: Joint positions, velocities, and efforts
- **geometry_msgs/Twist**: Linear and angular velocities
- **nav_msgs/Odometry**: Robot position and velocity in the environment
- **sensor_msgs/LaserScan**: Laser range data
- **sensor_msgs/Image**: Image data from cameras
- **sensor_msgs/Imu**: Inertial measurement unit data

## Service Definitions

### Common Services
- **std_srvs/Empty**: Simple trigger service
- **std_srvs/SetBool**: Toggle boolean parameters
- **std_srvs/Trigger**: Generic trigger with success/failure response

## Action Definitions

### Navigation Actions
- **nav2_msgs/NavigateToPose**: Navigate to a specific pose
- **control_msgs/FollowJointTrajectory**: Execute trajectory for joints

## Parameter Configuration

Each package defines parameters in YAML files:

```yaml
package_name:
  ros__parameters:
    parameter_name: parameter_value
    another_parameter: another_value
```

### Module-Specific Parameters

#### Module 1 Parameters
- `use_sim_time`: Whether to use simulation time (default: false)
- `publish_frequency`: Frequency of message publishing (default: 10.0)

#### Module 2 Parameters
- `enable_gpu_acceleration`: Enable GPU acceleration for simulation (default: true)
- `simulation_step_size`: Physics simulation step size (default: 0.001)

#### Module 3 Parameters
- `vslam_enabled`: Enable VSLAM system (default: true)
- `min_tracked_features`: Minimum features to maintain tracking (default: 50)

#### Module 4 Parameters
- `llm_response_timeout`: Maximum time to wait for LLM response (default: 10.0)
- `voice_activation_threshold`: Threshold for voice activity detection (default: 0.01)

## Launch File Parameters

Parameters can also be passed through launch files:

```python
DeclareLaunchArgument(
    'parameter_name',
    default_value='default_value',
    description='Parameter description'
)
```

## Error Handling

All nodes follow ROS 2 error handling conventions:
- Use RCLCPP logging macros for different log levels
- Return appropriate error codes
- Implement try-catch blocks for external API calls
- Gracefully handle missing parameters

## Best Practices

1. **Parameter Declaration**: Always declare parameters using `declare_parameter`
2. **Logging**: Use appropriate log levels (INFO, WARN, ERROR, DEBUG)
3. **Error Handling**: Implement proper error handling for all external interactions
4. **Resource Management**: Properly clean up resources in destructors
5. **Documentation**: Provide clear documentation for all public functions