# Data Model: Physical AI & Humanoid Robotics

## Overview
This document defines the key entities and data structures for the Physical AI & Humanoid Robotics curriculum. These entities represent the core concepts that students will interact with across all four modules of the curriculum.

## 1. Core Entities

### 1.1 Humanoid Robot Model
**Description**: The digital representation of the humanoid robot used across all modules.

**Fields**:
- `id`: Unique identifier for the robot model
- `name`: Friendly name for the robot (e.g., "Atlas", "NAO", "Custom_Humanoid_001")
- `urdf_path`: File path to the URDF description
- `sdf_path`: File path to the SDF description (if applicable)
- `collision_model`: Collision mesh for physics simulation
- `visual_model`: Visual mesh for rendering
- `joints`: Array of joint definitions with properties (name, type, limits, parent, child)
- `links`: Array of link definitions with properties (name, mass, inertia, geometry)
- `sensors`: Array of sensor configurations (LiDAR, cameras, IMUs, etc.)
- `actuators`: Array of actuator configurations for joints
- `kinematic_chain`: Structure defining the hierarchy of links and joints

**Validation Rules**:
- URDF and SDF files must be valid XML
- Joint limits must be physically plausible
- Mass and inertia values must be positive
- Kinematic chain must form a valid tree structure

**Relationships**:
- Used by: Gazebo simulation, Unity visualization, Isaac Sim
- Contains: Joints, Links, Sensors, Actuators

### 1.2 ROS 2 Node
**Description**: Represents a ROS 2 node that performs specific robot functionality.

**Fields**:
- `id`: Unique identifier for the node
- `name`: Name of the node
- `namespace`: Namespace under which the node runs
- `node_type`: Type of functionality (sensor_processing, navigation, manipulation, etc.)
- `publishers`: List of topics the node publishes to
- `subscribers`: List of topics the node subscribes to
- `services_provided`: List of services the node offers
- `services_used`: List of services the node consumes
- `actions_provided`: List of actions the node provides
- `actions_used`: List of actions the node uses
- `parameters`: Configuration parameters for the node

**Validation Rules**:
- Node name must be unique within namespace
- Topic names must follow ROS 2 naming conventions
- Parameter types must match declared types

**Relationships**:
- Communicates with: Other ROS 2 Nodes via topics, services, actions
- Belongs to: ROS 2 System

### 1.3 ROS 2 Topic
**Description**: Communication channel for streaming data between ROS 2 nodes.

**Fields**:
- `id`: Unique identifier for the topic
- `name`: Full topic name with namespaces
- `message_type`: ROS 2 message type (e.g., std_msgs/String, sensor_msgs/LaserScan)
- `publisher_count`: Number of publishers on this topic
- `subscriber_count`: Number of subscribers to this topic
- `qos_profile`: Quality of Service settings
- `description`: Brief description of the data published
- `frequency`: Expected publishing frequency (Hz)

**Validation Rules**:
- Topic name must follow ROS 2 conventions
- Message type must exist in ROS 2 message registry
- Frequency must be positive

**Relationships**:
- Connected to: Publishers (0..N), Subscribers (0..N)

### 1.4 Simulation Environment
**Description**: Defines the virtual world in which the robot operates.

**Fields**:
- `id`: Unique identifier for the environment
- `name`: Descriptive name
- `gazebo_world_path`: Path to the Gazebo world file
- `unity_scene_path`: Path to the Unity scene file (optional)
- `physics_properties`: Gravity, friction coefficients, etc.
- `objects`: List of static and dynamic objects in the environment
- `obstacles`: List of obstacles with positions and properties
- `goal_positions`: List of potential goal locations
- `spawn_positions`: List of possible robot spawn positions
- `lighting_conditions`: Lighting setup for both Gazebo and Unity

**Validation Rules**:
- World files must be valid
- Object positions must not overlap initially
- Environment must be contained within bounds

**Relationships**:
- Used by: Gazebo Simulation, Unity Visualization
- Contains: Objects, Obstacles

### 1.5 Sensor Configuration
**Description**: Defines the parameters and behavior of robot sensors.

**Fields**:
- `id`: Unique identifier for the sensor
- `name`: Name of the sensor
- `type`: Type of sensor (LiDAR, Camera, IMU, etc.)
- `frame_id`: TF frame in which the sensor data is published
- `update_rate`: Rate at which the sensor produces data
- `range_min`: Minimum detection range (if applicable)
- `range_max`: Maximum detection range (if applicable)
- `fov_horizontal`: Horizontal field of view (for cameras and LiDAR)
- `fov_vertical`: Vertical field of view (for cameras)
- `resolution`: Resolution of the sensor (for cameras)
- `noise_parameters`: Characteristics of sensor noise
- `mount_position`: Position and orientation relative to robot body

**Validation Rules**:
- Range values must be positive and min < max
- FOV values must be within physical limits
- Update rate must be positive

**Relationships**:
- Belongs to: Humanoid Robot Model
- Produces: Sensor Data Messages

### 1.6 Isaac Perception Pipeline
**Description**: Configuration for AI-based perception tasks using NVIDIA Isaac.

**Fields**:
- `id`: Unique identifier for the pipeline
- `name`: Name of the perception pipeline
- `algorithm_type`: Type of perception task (SLAM, Object Detection, Semantic Segmentation, etc.)
- `input_topics`: List of ROS topics from sensors
- `output_topics`: List of topics for processed perception data
- `model_paths`: Paths to AI models used in pipeline
- `gpu_settings`: GPU configuration for acceleration
- `confidence_threshold`: Threshold for detection confidence
- `processing_frequency`: Rate of perception processing

**Validation Rules**:
- Input and output topics must be valid ROS topics
- Model paths must exist and be accessible
- GPU settings must match available hardware

**Relationships**:
- Processes: Sensor Data Messages
- Integrates with: ROS 2 System

### 1.7 VLA Command
**Description**: Represents a voice command processed through Vision-Language-Action system.

**Fields**:
- `id`: Unique identifier for the command
- `voice_input`: Original voice recording or transcription
- `intent`: Extracted intent from the command
- `action_sequence`: Planned sequence of robot actions
- `confidence`: Confidence level in interpretation
- `validation_status`: Whether the plan is considered executable
- `execution_status`: Current status of action execution
- `timestamp`: When the command was received

**Validation Rules**:
- Action sequence must contain valid ROS commands
- Confidence must be between 0 and 1
- Intent must correspond to supported robot capabilities

**Relationships**:
- Transforms to: ROS 2 Action Sequence
- Interpreted by: LLM Cognitive Planning Engine

### 1.8 Learning Module
**Description**: Represents one of the four curriculum modules.

**Fields**:
- `id`: Unique identifier for the module
- `module_number`: Sequential number (1-4)
- `title`: Title of the module
- `duration_weeks`: Estimated duration in weeks
- `learning_objectives`: List of objectives students should achieve
- `prerequisites`: Knowledge required before starting the module
- `components`: List of curriculum components (theoretical, hands-on, assessments)
- `associated_entities`: Related entities covered in the module
- `week_breakdown`: Detailed breakdown of content by week

**Validation Rules**:
- Module number must be between 1 and 4
- Duration must be positive
- Prerequisites must form a valid dependency chain across modules

**Relationships**:
- Contains: Exercises, Assessments
- Covers: Core Entities like Robot Model, ROS Nodes, etc.

## 2. Relationships Between Entities

### 2.1 Hierarchical Relationships
- Humanoid Robot Model contains Joints, Links, Sensors, and Actuators
- Simulation Environment contains Objects and Obstacles
- Learning Module contains Exercises and Assessments

### 2.2 Associative Relationships
- ROS 2 Nodes publish/subscribe to ROS 2 Topics
- Isaac Perception Pipelines connect to Sensor Configurations
- VLA Commands transform to ROS 2 Action Sequences
- Learning Modules cover various Core Entities

### 2.3 Dependency Relationships
- Learning Modules have prerequisites based on previous modules
- Isaac Perception Pipelines depend on Sensor Configurations
- Simulation Environments depend on Humanoid Robot Models

## 3. State Models

### 3.1 Robot State
**Description**: Represents the robot's current condition during operation.

**States**:
- `idle`: Robot is powered on but not performing any tasks
- `initializing`: Robot is performing startup procedures
- `navigating`: Robot is moving to a goal position
- `manipulating`: Robot is performing manipulation tasks
- `waiting`: Robot is paused waiting for input or obstacle clearance
- `error`: Robot has encountered an error condition
- `charging`: Robot is charging its battery

**Transitions**:
- `idle` ↔ `initializing`: On system startup/shutdown
- `idle` → `navigating`: When navigation goal is received
- `idle` → `manipulating`: When manipulation task is received
- `navigating` ↔ `waiting`: When path is blocked
- `navigating` → `idle`: When goal is reached
- `manipulating` → `idle`: When task is completed
- Any state → `error`: When errors occur
- `error` → `idle`: When errors are resolved

### 3.2 Simulation State
**Description**: Represents the current state of the simulation environment.

**States**:
- `stopped`: Simulation is not running
- `paused`: Simulation is suspended
- `running`: Simulation is actively updating
- `recording`: Simulation data is being recorded
- `step_running`: Simulation advances one step at a time

**Transitions**:
- `stopped` → `running`: When simulation starts
- `running` → `paused`: When paused by user
- `paused` → `running`: When resumed by user
- `running` → `stopped`: When stopped by user
- `running` ↔ `recording`: When recording starts/stops
- `paused` → `step_running`: When entering step mode
- `step_running` → `paused`: When exiting step mode

### 3.3 Learning Progress State
**Description**: Tracks student progress through the curriculum.

**States**:
- `not_started`: Student hasn't begun the module
- `in_progress`: Student is actively working on the module
- `completed`: Student has finished all requirements
- `assessed`: Student's work has been graded
- `certified`: Student has received certification for the module

**Transitions**:
- `not_started` → `in_progress`: When student starts module
- `in_progress` → `completed`: When all activities are done
- `completed` → `assessed`: When instructor grades work
- `assessed` → `certified`: When passing grade is achieved
- `assessed` → `in_progress`: If student needs to resubmit work

## 4. Data Validation Rules

### 4.1 Unit Consistency
- All spatial measurements must use consistent units (meters)
- All temporal measurements must use consistent units (seconds)
- All angular measurements must use consistent units (radians)

### 4.2 Resource Constraints
- Simulation environments must fit within computational limits
- Robot models must not exceed specified polygon counts
- AI models must fit within available GPU memory

### 4.3 Safety Constraints
- Robot velocities and accelerations must remain within safe limits
- Joint positions and torques must not exceed physical limits
- Navigation plans must avoid collisions

## 5. Indexing and Performance Considerations

### 5.1 Common Queries
- Retrieve all sensors on a specific robot model
- Find all ROS nodes related to navigation
- List all simulation environments available

### 5.2 Indexing Recommendations
- Index robot models by name for quick lookup
- Index ROS topics by name for efficient subscription resolution
- Index simulation environments by category for filtering