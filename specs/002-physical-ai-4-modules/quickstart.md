# Quickstart Guide: Physical AI & Humanoid Robotics Curriculum

## Overview
This guide provides step-by-step instructions to set up your development environment for the 4-module Physical AI & Humanoid Robotics curriculum. This includes installing ROS 2, Gazebo simulation, Unity, NVIDIA Isaac, and related dependencies.

## Prerequisites
- **Operating System**: Ubuntu 22.04 LTS (preferred) or Windows 10/11 with WSL2
- **Hardware**: NVIDIA GPU with Compute Capability 6.0+ (GTX 1060 or better) with CUDA 11.8+
- **Memory**: 16GB RAM minimum (32GB recommended)
- **Storage**: 50GB free disk space

## Step 1: Install Ubuntu 22.04 LTS (If using Windows)

1. Enable Windows Subsystem for Linux v2 (WSL2):
   ```bash
   wsl --install -d Ubuntu-22.04
   ```

2. Launch the Ubuntu terminal and update packages:
   ```bash
   sudo apt update && sudo apt upgrade
   ```

## Step 2: Install ROS 2 Humble Hawksbill

1. Set up locale:
   ```bash
   locale-gen en_US.UTF-8
   export LANG=en_US.UTF-8
   ```

2. Set up sources:
   ```bash
   sudo apt update && sudo apt install curl gnupg lsb-release
   curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key | sudo apt-key add -
   echo "deb [arch=$(dpkg --print-architecture)] http://packages.ros.org/ros2/ubuntu $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/ros2.list
   ```

3. Install ROS 2 packages:
   ```bash
   sudo apt update
   sudo apt install ros-humble-desktop
   sudo apt install python3-colcon-common-extensions
   sudo apt install python3-rosdep
   ```

4. Initialize rosdep:
   ```bash
   sudo rosdep init
   rosdep update
   ```

5. Source ROS 2 in your bashrc:
   ```bash
   echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc
   source ~/.bashrc
   ```

## Step 3: Install Gazebo Simulation

1. Install Gazebo Garden:
   ```bash
   sudo apt install software-properties-common
   sudo add-apt-repository universe
   sudo apt update
   sudo apt install gz-harmonic
   ```

2. Test installation:
   ```bash
   gz sim
   ```

## Step 4: Install NVIDIA Isaac Dependencies

1. Install NVIDIA drivers (if not already installed):
   ```bash
   sudo apt install nvidia-driver-535
   ```

2. Install CUDA 11.8+:
   ```bash
   wget https://developer.download.nvidia.com/compute/cuda/11.8.0/local_installers/cuda_11.8.0_520.61.05_linux.run
   sudo sh cuda_11.8.0_520.61.05_linux.run
   echo 'export PATH=/usr/local/cuda/bin:$PATH' >> ~/.bashrc
   echo 'export LD_LIBRARY_PATH=/usr/local/cuda/lib64:$LD_LIBRARY_PATH' >> ~/.bashrc
   source ~/.bashrc
   ```

3. Install Isaac ROS dependencies:
   ```bash
   sudo apt install python3-pip
   pip3 install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu118
   pip3 install transformers openai
   ```

## Step 5: Install Additional Tools

1. Install Unity Hub and Unity 2022.3 LTS:
   - Download Unity Hub from: https://unity.com/download
   - Install Unity 2022.3 LTS with Linux Build Support

2. Install Git LFS for large file support:
   ```bash
   sudo apt install git-lfs
   git lfs install
   ```

3. Install Python development tools:
   ```bash
   pip3 install -U pip setuptools
   pip3 install rclpy rospkg catkin_pkg
   ```

## Step 6: Set up Development Workspace

1. Create ROS workspace:
   ```bash
   mkdir -p ~/physical_ai_ws/src
   cd ~/physical_ai_ws
   colcon build
   source install/setup.bash
   echo "source ~/physical_ai_ws/install/setup.bash" >> ~/.bashrc
   ```

2. Clone curriculum repository:
   ```bash
   cd ~/physical_ai_ws/src
   git clone https://github.com/your-org/physical-ai-humanoid-curriculum.git
   cd ~/physical_ai_ws
   rosdep install --from-paths src --ignore-src -r -y
   colcon build
   source install/setup.bash
   ```

## Step 7: Validate Installation

1. Test ROS 2 installation:
   ```bash
   ros2 run demo_nodes_cpp talker
   ```
   In a new terminal:
   ```bash
   ros2 run demo_nodes_py listener
   ```

2. Test Gazebo:
   ```bash
   gz sim -v 1 -r shapes.sdf
   ```

3. Test Python ROS interface:
   ```bash
   python3 -c "import rclpy; print('rclpy imported successfully')"
   ```

## Step 8: Launch Sample Robot Simulation

1. Start ROS 2 daemon:
   ```bash
   ros2 daemon start
   ```

2. Launch a sample robot in simulation:
   ```bash
   cd ~/physical_ai_ws
   source install/setup.bash
   ros2 launch examples_robot_bringup example_robot.launch.py
   ```

3. Visualize the robot in RViz:
   ```bash
   ros2 run rviz2 rviz2
   ```

## Module-Specific Setup

### Module 1: The Robotic Nervous System
- Ensure ROS 2 nodes, topics, and services are working properly
- Test rclpy Python integration
- Verify URDF robot model loading

### Module 2: The Digital Twin
- Test Gazebo physics simulation
- Install Unity robotics packages via Unity Package Manager
- Set up ROS-Unity bridge

### Module 3: The AI-Robot Brain
- Verify GPU acceleration is working
- Install Isaac Sim (requires NVIDIA Developer account)
- Test Isaac ROS packages

### Module 4: Vision-Language-Action
- Set up OpenAI API key for Whisper
- Install speech recognition dependencies
- Test LLM integration

## Troubleshooting

### ROS 2 Installation Issues
- If ROS packages are not installing, check your Ubuntu version: `lsb_release -a`
- Ensure your system clock is accurate: `sudo apt install ntpdate && sudo ntpdate -s time.nist.gov`

### Gazebo Not Opening
- Check if you're using X11 forwarding on WSL2:
  ```bash
  export DISPLAY=:0
  ```
- Install OpenGL support:
  ```bash
  sudo apt install mesa-utils
  glxinfo | grep "OpenGL renderer"
  ```

### GPU Not Detected
- Verify CUDA installation:
  ```bash
  nvidia-smi
  nvcc --version
  ```
- If using WSL2, ensure WSL GPU compute is enabled:
  ```bash
  wsl --update
  wsl --version
  ```

### Python Dependencies Issue
- Use virtual environment to avoid conflicts:
  ```bash
  python3 -m venv ~/ros_env
  source ~/ros_env/bin/activate
  pip3 install rclpy rospkg catkin_pkg
  ```

## Next Steps

After completing this setup, proceed to the curriculum modules in order:

1. **Module 1**: The Robotic Nervous System (ROS 2) - Begin with basic ROS 2 concepts
2. **Module 2**: The Digital Twin (Gazebo & Unity) - Learn simulation and visualization
3. **Module 3**: The AI-Robot Brain (NVIDIA Isaac) - Implement perception and navigation
4. **Module 4**: Vision-Language-Action (VLA) - Create natural human-robot interaction

Each module will build upon previous concepts, culminating in the capstone project: an autonomous humanoid robot responding to voice commands.