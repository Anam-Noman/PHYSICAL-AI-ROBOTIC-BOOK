#!/bin/bash

# Physical AI & Humanoid Robotics Curriculum Installation Script
# This script automates the setup of the complete development environment

set -e  # Exit immediately if a command exits with a non-zero status

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}Physical AI & Humanoid Robotics${NC}"
echo -e "${GREEN}Environment Installation Script${NC}"
echo -e "${GREEN}================================${NC}"
echo

# Check if running as root
if [ "$EUID" -eq 0 ]; then
    echo -e "${RED}Please do not run this script as root${NC}"
    exit 1
fi

# Check if Ubuntu 22.04
if ! lsb_release -d | grep -q "Ubuntu 22.04"; then
    echo -e "${RED}This script requires Ubuntu 22.04 LTS${NC}"
    echo "Current version: $(lsb_release -d)"
    exit 1
fi

# Function to print section headers
print_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}================================${NC}"
}

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

print_header "System Information Check"

echo -e "${YELLOW}Checking system specifications...${NC}"

# Check available disk space (min 20GB recommended)
available_space=$(df -k . | awk 'NR==2 {print int($4/1024/1024)}')
if [ $available_space -lt 20 ]; then
    echo -e "${RED}Warning: Less than 20GB of free space available. At least 20GB is recommended.${NC}"
else
    echo -e "${GREEN}Sufficient disk space available: ${available_space}GB${NC}"
fi

# Check RAM
total_ram=$(free -g | awk 'NR==2 {print $2}')
if [ $total_ram -lt 16 ]; then
    echo -e "${YELLOW}Warning: Less than 16GB of RAM available. 16GB or more is recommended.${NC}"
else
    echo -e "${GREEN}Sufficient RAM available: ${total_ram}GB${NC}"
fi

read -p "Do you want to continue with the installation? (y/N) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}Installation cancelled.${NC}"
    exit 0
fi

print_header "Installing System Dependencies"

sudo apt update
sudo apt install -y \
    curl \
    wget \
    gnupg \
    lsb-release \
    software-properties-common \
    python3-pip \
    python3-colcon-common-extensions \
    python3-rosdep \
    git \
    vim \
    build-essential \
    cmake \
    pkg-config \
    libusb-1.0-0-dev \
    libbluetooth-dev \
    libcwiid-dev \
    libopencv-dev \
    python3-opencv \
    net-tools \
    iputils-ping \
    usbutils \
    htop \
    tmux \
    openssh-server

echo -e "${GREEN}System dependencies installed${NC}"

print_header "Installing ROS 2 Humble Hawksbill"

# Add ROS 2 GPG key and repository
if [ ! -f /usr/share/keyrings/ros-archive-keyring.gpg ]; then
    sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $UBUNTU_CODENAME) main" | sudo tee /etc/apt/sources.list.d/ros2.list > /dev/null
fi

sudo apt update
sudo apt install -y ros-humble-desktop
sudo apt install -y ros-humble-ros-base
sudo apt install -y python3-rosinstall python3-rosinstall-generator python3-wstool build-essential

# Initialize rosdep
if [ ! -f /etc/ros/rosdep/sources.list.d/20-default.list ]; then
    sudo rosdep init
fi
rosdep update

echo -e "${GREEN}ROS 2 Humble installed${NC}"

print_header "Installing Gazebo Harmonic"

# Install Gazebo Harmonic
sudo apt install -y gz-harmonic

echo -e "${GREEN}Gazebo Harmonic installed${NC}"

print_header "Setting up NVIDIA Dependencies (if applicable)"

# Check for NVIDIA GPU
if command_exists nvidia-smi; then
    echo -e "${GREEN}NVIDIA GPU detected${NC}"
    nvidia-smi
    
    # Check if CUDA is installed
    if ! command_exists nvcc; then
        echo -e "${YELLOW}Installing CUDA 11.8...${NC}"
        wget https://developer.download.nvidia.com/compute/cuda/11.8.0/local_installers/cuda_11.8.0_520.61.05_linux.run
        sudo sh cuda_11.8.0_520.61.05_linux.run --silent --toolkit
        rm cuda_11.8.0_520.61.05_linux.run
        
        # Add CUDA to environment
        echo 'export PATH=/usr/local/cuda/bin:$PATH' >> ~/.bashrc
        echo 'export LD_LIBRARY_PATH=/usr/local/cuda/lib64:$LD_LIBRARY_PATH' >> ~/.bashrc
    else
        echo -e "${GREEN}CUDA already installed${NC}"
    fi
    
    # Install cuDNN
    echo -e "${YELLOW}Please manually install cuDNN from NVIDIA developer site if needed${NC}"
    echo "Download from: https://developer.nvidia.com/cudnn"
else
    echo -e "${YELLOW}No NVIDIA GPU detected. Skipping CUDA installation.${NC}"
fi

print_header "Installing Python Dependencies"

pip3 install --upgrade pip
pip3 install \
    rclpy \
    rospkg \
    catkin_pkg \
    opencv-python \
    torch torchvision torchaudio \
    transformers \
    openai \
    speechrecognition \
    pyaudio \
    cv-bridge \
    tf-transformations

echo -e "${GREEN}Python dependencies installed${NC}"

print_header "Installing Isaac ROS Dependencies"

# Check if NVIDIA GPU is available before installing Isaac packages
if command_exists nvidia-smi; then
    # Add Isaac ROS repository (placeholder - actual installation may vary)
    echo -e "${YELLOW}Installing Isaac ROS packages...${NC}"
    
    # Add Isaac ROS GPG key and repository
    curl -sSL https://repo.isaac-ros.aws.com/repos.key | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-isaacl-ros-archive-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/nvidia-isaacl-ros-archive-keyring.gpg] https://repo.isaac-ros.aws.com/ubuntu2204 stable main" | sudo tee /etc/apt/sources.list.d/nvidia-isaacl-ros.list > /dev/null
    
    sudo apt update
    sudo apt install -y nvidia-isaac-ros-core nvidia-isaac-ros-perception
else
    echo -e "${YELLOW}Skipping Isaac ROS installation (no NVIDIA GPU detected)${NC}"
fi

print_header "Installing Docusaurus Prerequisites"

# Install Node.js and npm
if ! command_exists node; then
    # Install Node.js 18.x (recommended for Docusaurus)
    curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
    sudo apt install -y nodejs
else
    echo -e "${GREEN}Node.js already installed${NC}"
fi

# Install Yarn
if ! command_exists yarn; then
    curl -sS https://dl.yarnpkg.com/debian/pubkey.gpg | sudo apt-key add -
    echo "deb https://dl.yarnpkg.com/debian/ stable main" | sudo tee /etc/apt/sources.list.d/yarn.list
    sudo apt update
    sudo apt install -y yarn
else
    echo -e "${GREEN}Yarn already installed${NC}"
fi

echo -e "${GREEN}Docusaurus prerequisites installed${NC}"

print_header "Setting up ROS Workspace"

# Create ROS workspace if it doesn't exist
WORKSPACE_DIR="$HOME/physical_ai_ws"
if [ ! -d "$WORKSPACE_DIR" ]; then
    mkdir -p "$WORKSPACE_DIR/src"
    echo -e "${GREEN}Created ROS workspace at $WORKSPACE_DIR${NC}"
else
    echo -e "${GREEN}ROS workspace already exists at $WORKSPACE_DIR${NC}"
fi

print_header "Creating Curriculum Directory Structure"

# Create the main curriculum project structure
if [ ! -d "$HOME/physical_ai_curriculum" ]; then
    mkdir -p "$HOME/physical_ai_curriculum"/{docusaurus,ros-workspaces/{module_1_basics_ws,module_2_simulation_ws,module_3_ai_ws,module_4_vla_ws,capstone_project},unity-assets/{humanoid-robot-models,environments,simulation-scenes,prefabs},isaac-sim-assets/{robot-models,environments},datasets/{simulation-data},tests/{module-1-tests,module-2-tests,module-3-tests,module-4-tests,integration-tests}}
    echo -e "${GREEN}Created curriculum directory structure${NC}"
else
    echo -e "${GREEN}Curriculum directory structure already exists${NC}"
fi

print_header "Setting up Docusaurus Project"

DOCUSAURUS_DIR="$HOME/physical_ai_curriculum/docusaurus"
if [ ! -d "$DOCUSAURUS_DIR" ]; then
    mkdir -p "$DOCUSAURUS_DIR"
    cd "$DOCUSAURUS_DIR"
    
    # Initialize a basic Docusaurus project
    npx create-docusaurus@latest . classic --typescript false --package-manager npm
    
    # Create basic structure for curriculum modules
    mkdir -p docs/{module-1-ros-nervous-system,module-2-digital-twin,module-3-ai-brain,module-4-vla,capstone-project}
    mkdir -p docs/module-1-ros-nervous-system/exercises
    mkdir -p docs/module-2-digital-twin/exercises
    mkdir -p docs/module-3-ai-brain/exercises
    mkdir -p docs/module-4-vla/exercises
    
    echo -e "${GREEN}Created Docusaurus project structure${NC}"
else
    echo -e "${GREEN}Docusaurus project already exists${NC}"
fi

print_header "Configuring Environment Variables"

# Add ROS setup to bashrc if not already there
if ! grep -q "source /opt/ros/humble/setup.bash" ~/.bashrc; then
    echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc
fi

if ! grep -q "physical_ai_ws/install/setup.bash" ~/.bashrc; then
    echo "source $WORKSPACE_DIR/install/setup.bash" >> ~/.bashrc
fi

# Source the environment in the current session
source /opt/ros/humble/setup.bash

print_header "Installing Additional Tools"

# Install Git LFS
if ! command_exists git-lfs; then
    curl -s https://packagecloud.io/install/repositories/github/git-lfs/script.deb.sh | sudo bash
    sudo apt-get install git-lfs
    git lfs install
fi

# Install other useful tools
sudo apt install -y \
    ripgrep \
    fd-find \
    bat \
    exa

echo -e "${GREEN}Additional tools installed${NC}"

print_header "Installation Summary"

echo -e "${GREEN}Installation completed!${NC}"
echo
echo "Next steps:"
echo "1. Run 'source ~/.bashrc' or open a new terminal"
echo "2. Go to your workspace: cd $WORKSPACE_DIR"
echo "3. Build any packages you add: colcon build"
echo "4. Go to Docusaurus directory: cd $DOCUSAURUS_DIR"
echo "5. Install Docusaurus dependencies: npm install"
echo "6. Start Docusaurus server: npm start"
echo
echo "The following components have been installed:"
echo "- ROS 2 Humble Hawksbill"
echo "- Gazebo Harmonic"
echo "- Python dependencies (rclpy, PyTorch, Transformers, etc.)"
echo "- Docusaurus for documentation"
echo "- Basic directory structure for the curriculum"
echo "- Git LFS for large file tracking"
echo
echo -e "${YELLOW}IMPORTANT: Please source your environment by running:${NC}"
echo "source ~/.bashrc"

print_header "Verification"

echo -e "${YELLOW}Running basic verification tests...${NC}"

# Verify ROS 2 installation
if command_exists ros2; then
    ROS_VERSION=$(ros2 --version)
    echo -e "${GREEN}✓ ROS 2 installed: $ROS_VERSION${NC}"
else
    echo -e "${RED}✗ ROS 2 not found${NC}"
fi

# Verify Gazebo installation
if command_exists gz; then
    GZ_VERSION=$(gz --version)
    echo -e "${GREEN}✓ Gazebo installed: $GZ_VERSION${NC}"
else
    echo -e "${RED}✗ Gazebo not found${NC}"
fi

# Verify Python packages
python3 -c "import rclpy" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Python rclpy module available${NC}"
else
    echo -e "${RED}✗ Python rclpy module not available${NC}"
fi

python3 -c "import torch" > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Python PyTorch module available${NC}"
else
    echo -e "${YELLOW}⚠ Python PyTorch module not available (may affect AI components)${NC}"
fi

echo
echo -e "${GREEN}Setup complete!${NC}"
echo -e "${YELLOW}Remember to run 'source ~/.bashrc' or open a new terminal window before continuing.${NC}"