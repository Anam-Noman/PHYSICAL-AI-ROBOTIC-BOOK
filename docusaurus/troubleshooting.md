---
title: Troubleshooting Guide
sidebar_position: 9
---

# Troubleshooting Guide

## Overview

This troubleshooting guide provides solutions for common issues encountered when working with the Physical AI & Humanoid Robotics curriculum. It covers problems related to ROS 2, simulation, AI integration, and VLA systems.

## ROS 2 Issues

### 1. ROS 2 Installation Problems

**Problem**: Cannot install ROS 2 Humble Hawksbill
**Solution**:
```bash
# Update package lists
sudo apt update

# Install prerequisites
sudo apt install software-properties-common
sudo add-apt-repository universe

# Add ROS 2 GPG key and repository
sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) main" | sudo tee /etc/apt/sources.list.d/ros2.list > /dev/null

# Update and install ROS 2
sudo apt update
sudo apt install ros-humble-desktop
sudo apt install python3-colcon-common-extensions
sudo apt install python3-rosdep
```

### 2. ROS 2 Environment Not Sourced

**Problem**: ROS 2 commands not found (e.g., `ros2 command not found`)
**Solution**:
```bash
# Add ROS 2 setup to bashrc
echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc
source ~/.bashrc

# Or source in current terminal
source /opt/ros/humble/setup.bash
```

### 3. ROS 2 Node Communication Issues

**Problem**: Nodes cannot communicate with each other
**Solution**:
```bash
# Check if ROS daemon is running
ros2 daemon status

# If not running, start it
ros2 daemon start

# Check if nodes can see each other
ros2 node list

# Check topic connections
ros2 topic list
ros2 topic info /topic_name

# Verify RMW implementation
printenv | grep RMW
```

### 4. Python ROS Packages Not Found

**Problem**: Import errors when using rclpy or other ROS 2 Python packages
**Solution**:
```bash
# Install Python ROS packages
pip3 install rclpy rospkg catkin_pkg

# Or use system packages
sudo apt install python3-rclpy python3-rospkg python3-catkin-pkg
```

## Simulation Issues (Gazebo)

### 1. Gazebo Won't Start

**Problem**: `gz sim` command fails to start
**Solution**:
```bash
# Update package lists
sudo apt update

# Install Gazebo Harmonic
sudo apt install gz-harmonic

# Check OpenGL support
glxinfo | grep "OpenGL renderer"

# If using WSL2, ensure X11 forwarding is set up
export DISPLAY=:0
```

### 2. Simulation Runs Slowly

**Problem**: Gazebo simulation runs at less than real-time speed
**Solution**:
1. Check `real_time_factor` in the world file:
```xml
<physics>
  <real_time_factor>1.0</real_time_factor>
</physics>
```

2. Increase update rate if needed:
```xml
<physics>
  <max_step_size>0.001</max_step_size>
</physics>
```

3. Reduce model complexity or turn off rendering for headless simulation:
```bash
gz sim -s
```

### 3. Robot Falls Through Ground

**Problem**: Robot model falls through the ground plane
**Solution**:
1. Verify collision geometries are properly defined in URDF/SDF
2. Check that inertia parameters are defined and reasonable
3. Verify physics parameters in the world file:
```xml
<surface>
  <friction>
    <ode>
      <mu>1.0</mu>
      <mu2>1.0</mu2>
    </ode>
  </friction>
  <contact>
    <ode>
      <kp>1e+16</kp>
      <kd>1e+13</kd>
    </ode>
  </contact>
</surface>
```

## AI/ROS Integration Issues

### 1. Isaac ROS Packages Not Available

**Problem**: Cannot find or install Isaac ROS packages
**Solution**:
```bash
# Add Isaac ROS repository
curl -sSL https://repo.isaac-ros.aws.com/repos.key | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-isaacl-ros-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/nvidia-isaacl-ros-archive-keyring.gpg] https://repo.isaac-ros.aws.com/ubuntu2204 stable main" | sudo tee /etc/apt/sources.list.d/nvidia-isaacl-ros.list

# Update and install
sudo apt update
sudo apt install nvidia-isaac-ros-core nvidia-isaac-ros-perception
```

### 2. GPU Not Detected

**Problem**: Isaac ROS packages don't recognize GPU
**Solution**:
```bash
# Check GPU
nvidia-smi

# Check CUDA installation
nvcc --version

# Install CUDA if not present
wget https://developer.download.nvidia.com/compute/cuda/11.8.0/local_installers/cuda_11.8.0_520.61.05_linux.run
sudo sh cuda_11.8.0_520.61.05_linux.run

# Add to environment
echo 'export PATH=/usr/local/cuda/bin:$PATH' >> ~/.bashrc
echo 'export LD_LIBRARY_PATH=/usr/local/cuda/lib64:$LD_LIBRARY_PATH' >> ~/.bashrc
source ~/.bashrc
```

### 3. Deep Learning Node Crashes

**Problem**: Isaac perception nodes crash or return errors
**Solution**:
1. Check GPU memory usage:
```bash
nvidia-smi
```

2. Verify TensorRT installation:
```bash
dpkg -l | grep tensorrt
```

3. Use appropriate image format and size for the model

## VLA (Vision-Language-Action) Issues

### 1. Whisper (Voice Recognition) Not Working

**Problem**: Voice commands not being processed
**Solution**:
1. Check if microphone is accessible:
```bash
# List audio devices
arecord -l

# Test recording
arecord -D hw:0,0 -f cd test.wav
```

2. Verify OpenAI API key is set:
```bash
export OPENAI_API_KEY="your-api-key-here"
echo $OPENAI_API_KEY
```

### 2. LLM Cognitive Planner Not Responding

**Problem**: Cognitive planner doesn't generate action sequences
**Solution**:
1. Verify API key is set:
```bash
echo $OPENAI_API_KEY
```

2. Check network connectivity:
```bash
curl -I https://api.openai.com/
```

3. Test LLM connection separately:
```python
import openai
openai.api_key = os.getenv("OPENAI_API_KEY")
response = openai.ChatCompletion.create(
  model="gpt-3.5-turbo",
  messages=[{"role": "user", "content": "Hello"}]
)
print(response)
```

### 3. Safety Validation Blocking Valid Commands

**Problem**: Voice commands are being blocked by safety validator
**Solution**:
1. Check the safety validator configuration:
```yaml
# In config/safety_limits.yaml
voice_validator:
  ros__parameters:
    allowed_commands: ["move forward", "move backward", "turn left", "turn right", "stop"]
    dangerous_keywords: ["shutdown", "power off", "kill", "destroy", "harm"]
```

2. Adjust the validation rules as needed

## ROS 2 Workspace Issues

### 1. Colcon Build Fails

**Problem**: `colcon build` fails with various errors
**Solution**:
```bash
# Clean build artifacts
rm -rf build/ install/ log/

# Update dependencies
rosdep update
rosdep install --from-paths src --ignore-src -r -y

# Build specific package
colcon build --packages-select package_name

# Verbose build for debugging
colcon build --packages-select package_name --event-handlers console_direct+
```

### 2. Package Not Found

**Problem**: `ros2 run` or `ros2 launch` says package not found
**Solution**:
```bash
# Source the workspace
cd ~/physical_ai_ws
source install/setup.bash

# Or add to bashrc
echo "source ~/physical_ai_ws/install/setup.bash" >> ~/.bashrc
source ~/.bashrc

# Check if package is built
colcon list
ros2 pkg list | grep package_name
```

## Common Simulation Error Messages

### 1. "libgazebo_ros_factory.so: cannot open shared object file"

**Problem**: Gazebo plugins fail to load
**Solution**:
```bash
# Install Gazebo ROS packages
sudo apt install ros-humble-gazebo-ros-pkgs

# Check plugin path
echo $GAZEBO_PLUGIN_PATH
```

### 2. "No pylon camera device found" (for Allied Vision cameras)

**Problem**: Camera plugin fails in simulation
**Solution**: This is typically a real hardware issue; in simulation, use different camera plugins that don't require physical devices.

## Unity Integration Issues

### 1. ROS Unity Connection Fails

**Problem**: Unity client cannot connect to ROS bridge
**Solution**:
1. Ensure ROS TCP Connector is installed in Unity:
   - Add the `Unity.Robotics.ROS.TCPConnector` package via Unity Package Manager

2. Check connection settings in Unity:
   - Verify IP address (127.0.0.1 for local) and port (usually 10000)

3. Run ROS bridge:
```bash
pip3 install rosbridge-suite
ros2 launch rosbridge_server rosbridge_websocket_launch.xml
```

### 2. Unity Robot Model Import Issues

**Problem**: Robot model doesn't import correctly in Unity
**Solution**:
1. Ensure model is exported as .fbx or .dae format
2. Check that Unity Humanoid setup is configured:
   - Window → Animation → Avatar → Configure
   - Match bone names to Unity's expected naming

## Performance Issues

### 1. High CPU Usage

**Problem**: System runs slowly during simulation
**Solution**:
1. Reduce simulation update rates in configuration files
2. Lower graphics quality in Gazebo/Unity
3. Close unnecessary applications
4. Use headless mode if graphics not needed

### 2. Memory Leaks

**Problem**: Process memory usage increases over time
**Solution**:
1. Check for proper resource cleanup in custom nodes
2. Verify publisher/subscriber destructors are called
3. Monitor with `htop` or `ros2 doctor`

## Debugging Strategies

### 1. ROS 2 Debugging

```bash
# View all topics
ros2 topic list

# Echo a topic
ros2 topic echo /topic_name

# Check node info
ros2 node info node_name

# Check service info
ros2 service list
ros2 service call /service_name service_type "{request_data}"

# View all nodes
rqt_graph
```

### 2. Logging and Monitoring

```bash
# Start nodes with logging
ros2 run package_name node_name --ros-args --log-level info

# Monitor system resources
ros2 run top top

# Check ROS 2 health
ros2 doctor
```

### 3. Using rqt Tools

Install and use rqt for visual debugging:
```bash
sudo apt install ros-humble-rqt ros-humble-rqt-common-plugins
rqt
```

## Network and Communication Issues

### 1. Multi-robot Communication

**Problem**: Multiple robots interfere with each other's communication
**Solution**:
```bash
# Use different ROS domains
export ROS_DOMAIN_ID=1  # For robot 1
export ROS_DOMAIN_ID=2  # For robot 2
```

### 2. Remote ROS Communication

**Problem**: ROS nodes on different machines don't communicate
**Solution**:
```bash
# Set ROS IP addresses
export ROS_IP=local_ip_address
export ROS_HOSTNAME=local_hostname
export ROS_MASTER_URI=http://master_ip_address:11311
```

## Troubleshooting Checklist

Before seeking help:

1. **Environment Setup**:
   - [ ] ROS 2 is sourced (`source /opt/ros/humble/setup.bash`)
   - [ ] Workspace is sourced (`source install/setup.bash`)
   - [ ] All dependencies are installed

2. **Basic Functionality**:
   - [ ] Basic ROS 2 commands work (e.g., `ros2 topic list`)
   - [ ] Demo nodes run (e.g., `ros2 run demo_nodes_cpp talker`)
   - [ ] Appropriate hardware is available

3. **Package Building**:
   - [ ] Packages build without errors (`colcon build`)
   - [ ] All dependencies are correctly listed in `package.xml`
   - [ ] CMakeLists.txt is properly configured

4. **System Resources**:
   - [ ] Adequate CPU and memory available
   - [ ] GPU drivers and CUDA are properly installed (for AI components)
   - [ ] Network connectivity is available (for cloud services)

If you encounter issues not covered in this guide, please check the ROS 2 documentation or create an issue in the curriculum repository with detailed information about your system configuration, steps to reproduce the issue, and any error messages received.