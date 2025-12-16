# Voice Command Exercise

## Objective

In this exercise, you will implement voice recognition using OpenAI Whisper or similar technology, process natural language commands, and integrate voice commands with ROS 2 systems for robot control.

## Prerequisites

- Completed Modules 1-3
- ROS 2 Humble Hawksbill installed
- Python with speech recognition capabilities
- (Optional) Access to OpenAI API or local Whisper model

## Tasks

### Task 1: Set Up Speech Recognition Environment

1. Create a new ROS 2 package for voice processing:
   ```bash
   cd ~/ros2_ws/src
   ros2 pkg create --build-type ament_python voice_commands_exercises
   cd voice_commands_exercises
   ```

2. Create the necessary directory structure:
   ```bash
   mkdir -p voice_commands_exercises/launch
   mkdir -p voice_commands_exercises/config
   ```

3. Install required dependencies:
   ```bash
   pip3 install SpeechRecognition pyaudio openai numpy
   # For Whisper (optional, requires additional setup):
   # pip3 install git+https://github.com/openai/whisper.git
   ```

### Task 2: Create Basic Voice Recognition Node

1. Create a voice recognition node (`voice_recognizer.py`):
   ```python
   import rclpy
   from rclpy.node import Node
   import speech_recognition as sr
   import threading
   import time
   from std_msgs.msg import String
   from geometry_msgs.msg import Twist


   class VoiceRecognizer(Node):

       def __init__(self):
           super().__init__('voice_recognizer')
           
           # Publisher for recognized commands
           self.command_publisher = self.create_publisher(String, 'voice_commands', 10)
           
           # Publisher for velocity commands
           self.velocity_publisher = self.create_publisher(Twist, 'cmd_vel', 10)
           
           # Create speech recognizer
           self.recognizer = sr.Recognizer()
           self.microphone = sr.Microphone()
           
           # Adjust for ambient noise
           with self.microphone as source:
               self.get_logger().info("Adjusting for ambient noise...")
               self.recognizer.adjust_for_ambient_noise(source)
               self.get_logger().info("Ambient noise adjustment complete")
           
           # Start voice recognition in a separate thread
           self.recognition_thread = threading.Thread(target=self.recognize_speech, daemon=True)
           self.recognition_thread.start()
           
           self.get_logger().info('Voice Recognizer node started')

       def recognize_speech(self):
           while rclpy.ok():
               try:
                   self.get_logger().info("Listening for speech...")
                   
                   # Listen for speech with timeout
                   with self.microphone as source:
                       audio = self.recognizer.listen(source, timeout=5, phrase_time_limit=5)
                   
                   # Recognize speech using Google Web Speech API
                   try:
                       # For this exercise, we'll use Google's speech recognition
                       # In a real implementation, you might use Whisper or another service
                       text = self.recognizer.recognize_google(audio)
                       self.get_logger().info(f"Recognized: {text}")
                       
                       # Publish the recognized command
                       command_msg = String()
                       command_msg.data = text
                       self.command_publisher.publish(command_msg)
                       
                       # Process the command to control the robot
                       self.process_command(text)
                       
                   except sr.UnknownValueError:
                       self.get_logger().warn("Could not understand audio")
                   except sr.RequestError as e:
                       self.get_logger().error(f"Could not request results; {e}")
               
               except sr.WaitTimeoutError:
                   # This is expected when no speech is detected within timeout
                   continue
               except Exception as e:
                   self.get_logger().error(f"Error in speech recognition: {e}")
                   time.sleep(1)  # Brief pause to avoid tight loop

       def process_command(self, command):
           """Process the recognized command and convert to robot actions"""
           # Convert to lowercase for easier processing
           command_lower = command.lower()
           
           # Create velocity command
           vel_msg = Twist()
           
           # Simple command mapping
           if 'forward' in command_lower or 'go' in command_lower:
               vel_msg.linear.x = 0.5
               self.get_logger().info("Moving forward")
           elif 'backward' in command_lower or 'back' in command_lower:
               vel_msg.linear.x = -0.5
               self.get_logger().info("Moving backward")
           elif 'left' in command_lower:
               vel_msg.angular.z = 0.5
               self.get_logger().info("Turning left")
           elif 'right' in command_lower:
               vel_msg.angular.z = -0.5
               self.get_logger().info("Turning right")
           elif 'stop' in command_lower or 'halt' in command_lower:
               # Already zero, but being explicit
               self.get_logger().info("Stopping robot")
           else:
               self.get_logger().info(f"Command '{command}' not recognized")
               return
           
           # Publish velocity command
           self.velocity_publisher.publish(vel_msg)


   def main(args=None):
       rclpy.init(args=args)
       voice_recognizer = VoiceRecognizer()
       
       try:
           # Use multi-threaded executor to handle both ROS and speech recognition
           executor = rclpy.executors.MultiThreadedExecutor()
           executor.add_node(voice_recognizer)
           executor.spin()
       except KeyboardInterrupt:
           pass
       finally:
           voice_recognizer.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

### Task 3: Create an Advanced Voice Command Processor

1. Create a more sophisticated command processing node (`advanced_voice_processor.py`):
   ```python
   import rclpy
   from rclpy.node import Node
   from std_msgs.msg import String
   from geometry_msgs.msg import Twist, Vector3
   from nav_msgs.msg import Odometry
   import json
   import re
   from typing import Dict, List, Optional


   class AdvancedVoiceProcessor(Node):

       def __init__(self):
           super().__init__('advanced_voice_processor')
           
           # Subscriptions
           self.voice_sub = self.create_subscription(
               String,
               'voice_commands',
               self.voice_callback,
               10)
           
           # Publishers
           self.cmd_pub = self.create_publisher(Twist, 'cmd_vel', 10)
           self.action_pub = self.create_publisher(String, 'robot_actions', 10)
           self.status_pub = self.create_publisher(String, 'voice_status', 10)
           
           # Robot state (for more complex commands)
           self.robot_position = Vector3()
           self.robot_orientation = Vector3()
           
           # Command patterns for natural language processing
           self.command_patterns = {
               'move_to': [
                   r'move to (.+)',
                   r'go to (.+)',
                   r'go to the (.+)',
                   r'go (.+)'
               ],
               'grasp': [
                   r'pick up (.+)',
                   r'grasp (.+)',
                   r'grab (.+)',
                   r'take (.+)'
               ],
               'navigate': [
                   r'go forward',
                   r'go backward',
                   r'move forward',
                   r'move backward'
               ],
               'rotate': [
                   r'turn left',
                   r'turn right',
                   r'rotate left',
                   r'rotate right'
               ],
               'action': [
                   r'clean room',
                   r'take a tour',
                   r'inspect area'
               ]
           }
           
           # Object locations (in a real system, this would come from perception)
           self.known_locations = {
               'kitchen': (2.0, 0.0, 0.0),
               'living room': (-1.0, 1.0, 0.0),
               'bedroom': (-2.0, -1.0, 0.0),
               'office': (1.0, -2.0, 0.0),
               'dining room': (0.0, 2.0, 0.0)
           }
           
           self.get_logger().info('Advanced Voice Processor node started')

       def voice_callback(self, msg):
           command = msg.data.lower().strip()
           self.get_logger().info(f'Received voice command: "{command}"')
           
           # Publish status
           status_msg = String()
           status_msg.data = f"Processing command: {command}"
           self.status_pub.publish(status_msg)
           
           # Determine intent and execute action
           intent, params = self.parse_command(command)
           
           if intent:
               self.get_logger().info(f'Parsed intent: {intent}, params: {params}')
               self.execute_intent(intent, params)
           else:
               self.get_logger().warn(f'Could not parse command: {command}')
               self.respond("I didn't understand that command.")

       def parse_command(self, command: str) -> tuple:
           """Parse the natural language command and extract intent and parameters"""
           command = command.lower().strip()
           
           # Check for each pattern type
           for intent, patterns in self.command_patterns.items():
               for pattern in patterns:
                   # Handle complex patterns with object extraction
                   if intent in ['move_to', 'grasp']:
                       # Use regex with capture groups
                       match = re.search(pattern, command)
                       if match:
                           object_name = match.group(1)
                           return intent, {'object': object_name}
                   else:
                       # Simple keyword matching
                       if re.search(pattern, command):
                           return intent, {}
           
           # If no patterns match, try location-based navigation
           for location, coords in self.known_locations.items():
               if location in command:
                   return 'move_to', {'location': location, 'coordinates': coords}
           
           return None, {}

       def execute_intent(self, intent: str, params: Dict):
           """Execute the parsed intent"""
           if intent == 'navigate':
               self.handle_navigation(params)
           elif intent == 'rotate':
               self.handle_rotation(params)
           elif intent == 'move_to':
               self.handle_move_to(params)
           elif intent == 'grasp':
               self.handle_grasp(params)
           elif intent == 'action':
               self.handle_complex_action(params)
           else:
               self.respond(f"Unknown intent: {intent}")

       def handle_navigation(self, params: Dict):
           """Handle basic navigation commands"""
           command = Twist()
           
           if 'forward' in str(params) or params == {}:
               command.linear.x = 0.5
           elif 'backward' in str(params):
               command.linear.x = -0.5
           
           self.cmd_pub.publish(command)
           self.respond("Moving as requested.")

       def handle_rotation(self, params: Dict):
           """Handle rotation commands"""
           command = Twist()
           
           if 'left' in str(params):
               command.angular.z = 0.5
               self.respond("Turning left.")
           elif 'right' in str(params):
               command.angular.z = -0.5
               self.respond("Turning right.")
           
           self.cmd_pub.publish(command)

       def handle_move_to(self, params: Dict):
           """Handle move to location commands"""
           if 'location' in params:
               location = params['location']
               coords = params['coordinates']
               self.respond(f"Moving to {location} at coordinates {coords}")
               
               # In a real implementation, this would trigger navigation
               # For now, we'll send a placeholder action
               action_msg = String()
               action_msg.data = f"NAVIGATE_TO|{location}|{coords[0]}|{coords[1]}"
               self.action_pub.publish(action_msg)
           elif 'object' in params:
               obj = params['object']
               self.respond(f"Looking for {obj} to navigate to it.")
               
               # Placeholder for object-specific navigation
               action_msg = String()
               action_msg.data = f"FIND_AND_NAVIGATE_TO|{obj}"
               self.action_pub.publish(action_msg)

       def handle_grasp(self, params: Dict):
           """Handle grasping commands"""
           if 'object' in params:
               obj = params['object']
               self.respond(f"Attempting to grasp {obj}")
               
               # In a real implementation, this would trigger manipulation
               action_msg = String()
               action_msg.data = f"GRASP_OBJECT|{obj}"
               self.action_pub.publish(action_msg)

       def handle_complex_action(self, params: Dict):
           """Handle complex multi-step actions"""
           command = self.get_current_msg().data.lower()
           
           if 'clean room' in command:
               self.respond("Starting room cleaning routine. I will navigate to different areas and look for items to pick up.")
               action_msg = String()
               action_msg.data = "CLEANING_ROUTINE_START"
               self.action_pub.publish(action_msg)
           elif 'take a tour' in command:
               self.respond("Starting guided tour. I will navigate to various points of interest.")
               action_msg = String()
               action_msg.data = "TOUR_ROUTINE_START"
               self.action_pub.publish(action_msg)
           elif 'inspect area' in command:
               self.respond("Starting area inspection. I will look around and report findings.")
               action_msg = String()
               action_msg.data = "INSPECTION_ROUTINE_START"
               self.action_pub.publish(action_msg)

       def respond(self, message: str):
           """Provide feedback to the user"""
           self.get_logger().info(f"Response: {message}")
           # In a real system, this might trigger text-to-speech

       def get_current_msg(self):
           """Helper to access the current message being processed"""
           # This is a placeholder - in a real implementation, 
           # you'd have access to the current message context
           return String(data="")


   def main(args=None):
       rclpy.init(args=args)
       processor = AdvancedVoiceProcessor()
       
       try:
           rclpy.spin(processor)
       except KeyboardInterrupt:
           pass
       finally:
           processor.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

### Task 4: Update setup.py

1. Update the setup.py file:
   ```python
   from setuptools import find_packages, setup

   package_name = 'voice_commands_exercises'

   setup(
       name=package_name,
       version='0.0.0',
       packages=find_packages(exclude=['test']),
       data_files=[
           ('share/ament_index/resource_index/packages',
           ['resource/' + package_name]),
           ('share/' + package_name, ['package.xml']),
       ],
       install_requires=['setuptools'],
       zip_safe=True,
       maintainer='your_name',
       maintainer_email='your_email@example.com',
       description='Examples of voice command processing in ROS 2',
       license='Apache-2.0',
       tests_require=['pytest'],
       entry_points={
           'console_scripts': [
               'voice_recognizer = voice_commands_exercises.voice_recognizer:main',
               'advanced_voice_processor = voice_commands_exercises.advanced_voice_processor:main',
           ],
       },
   )
   ```

### Task 5: Create a Voice Command Launcher

1. Create a launch file (`launch/voice_system.launch.py`):
   ```python
   from launch import LaunchDescription
   from launch_ros.actions import Node
   from ament_index_python.packages import get_package_share_directory
   import os


   def generate_launch_description():
       # Voice recognizer node
       voice_recognizer = Node(
           package='voice_commands_exercises',
           executable='voice_recognizer',
           name='voice_recognizer',
           output='screen'
       )

       # Advanced voice processor node
       advanced_processor = Node(
           package='voice_commands_exercises',
           executable='advanced_voice_processor',
           name='advanced_voice_processor',
           output='screen'
       )

       # Robot simulator (for testing without real hardware)
       robot_simulator = Node(
           package='voice_commands_exercises',
           executable='robot_simulator',  # We'll create this next
           name='robot_simulator',
           output='screen'
       )

       return LaunchDescription([
           voice_recognizer,
           advanced_processor,
           # robot_simulator  # Add if you create the simulator
       ])
   ```

### Task 6: Create a Simple Robot Simulator for Testing

1. Create a simple robot simulator (`robot_simulator.py`) for testing without hardware:
   ```python
   import rclpy
   from rclpy.node import Node
   from geometry_msgs.msg import Twist, Vector3
   from std_msgs.msg import String
   import time


   class RobotSimulator(Node):

       def __init__(self):
           super().__init__('robot_simulator')
           
           # Subscription to velocity commands
           self.cmd_sub = self.create_subscription(
               Twist,
               'cmd_vel',
               self.cmd_callback,
               10)
           
           # Subscription to actions
           self.action_sub = self.create_subscription(
               String,
               'robot_actions',
               self.action_callback,
               10)
           
           # Robot state
           self.position = Vector3(x=0.0, y=0.0, z=0.0)
           self.orientation = Vector3(x=0.0, y=0.0, z=0.0)
           
           # Timer for position updates
           self.timer = self.create_timer(0.1, self.update_position)
           
           self.get_logger().info('Robot Simulator node started')

       def cmd_callback(self, msg):
           """Handle velocity commands"""
           linear_vel = msg.linear.x
           angular_vel = msg.angular.z
           
           self.get_logger().info(f'Received command - Linear: {linear_vel}, Angular: {angular_vel}')
           
           # Update internal state based on velocity
           # This is a simplified model
           dt = 0.1  # Time step from timer
           self.position.x += linear_vel * dt * 0.1  # Simplified movement
           self.position.y += linear_vel * dt * 0.1  # Simplified movement
           self.orientation.z += angular_vel * dt * 0.1  # Simplified rotation

       def action_callback(self, msg):
           """Handle complex actions"""
           action = msg.data
           self.get_logger().info(f'Executing complex action: {action}')
           
           # Process different types of actions
           if action.startswith('NAVIGATE_TO'):
               parts = action.split('|')
               if len(parts) >= 4:
                   location = parts[1]
                   target_x = float(parts[2])
                   target_y = float(parts[3])
                   self.get_logger().info(f'Navigating to {location} at ({target_x}, {target_y})')
           elif action.startswith('GRASP_OBJECT'):
               parts = action.split('|')
               if len(parts) >= 2:
                   obj = parts[1]
                   self.get_logger().info(f'Trying to grasp {obj}')
           elif action == 'CLEANING_ROUTINE_START':
               self.get_logger().info('Starting cleaning routine')
           elif action == 'TOUR_ROUTINE_START':
               self.get_logger().info('Starting tour routine')
           elif action == 'INSPECTION_ROUTINE_START':
               self.get_logger().info('Starting inspection routine')

       def update_position(self):
           """Update robot position based on current velocities"""
           # In a real simulator, this would integrate velocities over time
           pass


   def main(args=None):
       rclpy.init(args=args)
       simulator = RobotSimulator()
       
       try:
           rclpy.spin(simulator)
       except KeyboardInterrupt:
           pass
       finally:
           simulator.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

2. Add the simulator to setup.py:
   ```python
   entry_points={
       'console_scripts': [
           'voice_recognizer = voice_commands_exercises.voice_recognizer:main',
           'advanced_voice_processor = voice_commands_exercises.advanced_voice_processor:main',
           'robot_simulator = voice_commands_exercises.robot_simulator:main',
       ],
   },
   ```

### Task 7: Build and Test the Voice System

1. Build your package:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select voice_commands_exercises
   source install/setup.bash
   ```

2. Run the voice command system:
   ```bash
   ros2 launch voice_commands_exercises voice_system.launch.py
   ```

3. In another terminal, monitor the voice commands:
   ```bash
   ros2 topic echo /voice_commands
   ```

4. In another terminal, monitor the robot actions:
   ```bash
   ros2 topic echo /robot_actions
   ```

### Task 8: Create a Test Script for Voice Commands

1. Create a test script (`test_voice_commands.py`) that publishes test voice commands:
   ```python
   import rclpy
   from rclpy.node import Node
   from std_msgs.msg import String
   import time
   import sys


   class VoiceCommandTester(Node):

       def __init__(self):
           super().__init__('voice_command_tester')
           
           # Publisher for test commands
           self.test_publisher = self.create_publisher(String, 'voice_commands', 10)
           
           # Timer to send test commands
           self.timer = self.create_timer(5.0, self.send_test_command)
           self.command_index = 0
           
           self.test_commands = [
               "Go forward",
               "Turn left",
               "Turn right", 
               "Go to kitchen",
               "Go to living room",
               "Pick up the cup",
               "Clean the room",
               "Take a tour",
               "Inspect area"
           ]
           
           self.get_logger().info('Voice Command Tester node started')

       def send_test_command(self):
           if self.command_index < len(self.test_commands):
               command = self.test_commands[self.command_index]
               self.get_logger().info(f'Sending test command: {command}')
               
               msg = String()
               msg.data = command
               self.test_publisher.publish(msg)
               
               self.command_index += 1
           else:
               self.get_logger().info('All test commands sent')
               # Cancel the timer after all commands are sent
               self.timer.cancel()


   def main(args=None):
       rclpy.init(args=args)
       tester = VoiceCommandTester()
       
       try:
           rclpy.spin(tester)
       except KeyboardInterrupt:
           pass
       finally:
           tester.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

2. Add the tester to setup.py:
   ```python
   entry_points={
       'console_scripts': [
           'voice_recognizer = voice_commands_exercises.voice_recognizer:main',
           'advanced_voice_processor = voice_commands_exercises.advanced_voice_processor:main',
           'robot_simulator = voice_commands_exercises.robot_simulator:main',
           'voice_command_tester = voice_commands_exercises.test_voice_commands:main',
       ],
   },
   ```

3. Rebuild and test:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select voice_commands_exercises
   source install/setup.bash
   
   # Terminal 1: Run the voice system
   ros2 launch voice_commands_exercises voice_system.launch.py
   
   # Terminal 2: Run the tester (after the system is running)
   ros2 run voice_commands_exercises voice_command_tester
   ```

## Assessment

Complete the following to verify your understanding:

1. Integrate OpenAI Whisper for more accurate voice recognition
2. Implement intent recognition using a machine learning model
3. Add voice feedback using text-to-speech to confirm understanding
4. Create a more sophisticated command parser that handles complex sentences
5. Evaluate the accuracy and response time of your voice command system

## Resources

- [Speech Recognition Library](https://pypi.org/project/SpeechRecognition/)
- [OpenAI Whisper Documentation](https://github.com/openai/whisper)
- [ROS 2 Audio Processing](https://docs.ros.org/en/humble/How-To-Guides/Audio-processing.html)
- [Natural Language Processing for Robotics](https://www.cs.cmu.edu/~mzipperle/papers/NLP_Robotics.pdf)