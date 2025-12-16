# Use ROS 2 Humble Hawksbill as the base image
FROM ros:humble

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive
ENV ROS_DISTRO=humble

# Set the working directory
WORKDIR /workspace

# Install necessary dependencies
RUN apt-get update && apt-get install -y \
    python3-pip \
    python3-colcon-common-extensions \
    python3-rosdep \
    wget \
    git \
    curl \
    vim \
    && rm -rf /var/lib/apt/lists/*

# Install additional Python dependencies
RUN pip3 install --upgrade pip && \
    pip3 install rclpy rospkg catkin_pkg torch torchvision torchaudio \
    transformers openai

# Install Gazebo Harmonic
RUN apt-get update && \
    apt-get install -y wget gnupg lsb-release && \
    wget https://packages.osrfoundation.org/gazebo.gpg -O /usr/share/keyrings/pkgs-osrf-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/pkgs-osrf-archive-keyring.gpg] http://packages.osrfoundation.org/gazebo/ubuntu-stable $(lsb_release -cs) main" | tee /etc/apt/sources.list.d/gazebo-stable.list > /dev/null && \
    apt-get update && \
    apt-get install -y gz-harmonic && \
    rm -rf /var/lib/apt/lists/*

# Source ROS 2 environment
SHELL ["/bin/bash", "-c"]
RUN echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc

# Copy the workspace
COPY ros-workspaces/ /workspace/ros-workspaces/

# Install ROS dependencies
RUN source /opt/ros/humble/setup.bash && \
    cd /workspace/ros-workspaces && \
    rosdep install --from-paths src --ignore-src -r -y

# Build the workspace
RUN source /opt/ros/humble/setup.bash && \
    cd /workspace/ros-workspaces && \
    colcon build

# Source the built workspace
RUN echo "source /workspace/ros-workspaces/install/setup.bash" >> ~/.bashrc

# Set up entrypoint
RUN echo '#!/bin/bash\nsource /opt/ros/humble/setup.bash\nsource /workspace/ros-workspaces/install/setup.bash\nexec "$@"' > /entrypoint.sh && chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
CMD ["/bin/bash"]