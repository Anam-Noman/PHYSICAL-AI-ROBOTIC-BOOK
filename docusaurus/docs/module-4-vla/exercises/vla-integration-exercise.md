# VLA Integration Exercise

## Objective

In this exercise, you will integrate vision, language, and action components into a complete Vision-Language-Action (VLA) system, implement multimodal interaction capabilities, and create a full conversational robotics interface.

## Prerequisites

- Completed Modules 1-3
- ROS 2 Humble Hawksbill installed
- Access to perception systems (camera, object detection)
- LLM integration capabilities
- Voice processing capabilities

## Tasks

### Task 1: Set Up the Complete VLA System

1. Create a new ROS 2 package for the full VLA integration:
   ```bash
   cd ~/ros2_ws/src
   ros2 pkg create --build-type ament_python vla_integration_exercises
   cd vla_integration_exercises
   ```

2. Create the necessary directory structure:
   ```bash
   mkdir -p vla_integration_exercises/launch
   mkdir -p vla_integration_exercises/config
   mkdir -p vla_integration_exercises/nodes
   ```

3. Install required dependencies:
   ```bash
   pip3 install openai transformers torch torchvision torchaudio numpy matplotlib opencv-python
   ```

### Task 2: Create the VLA Coordinator Node

1. Create the main VLA coordinator node (`vla_coordinator.py`):
   ```python
   import rclpy
   from rclpy.node import Node
   from std_msgs.msg import String, Bool
   from sensor_msgs.msg import Image
   from geometry_msgs.msg import Twist
   from cv_bridge import CvBridge
   import json
   import numpy as np
   import cv2
   from typing import Dict, List, Any, Optional
   import threading
   import queue


   class VLACoordinator(Node):

       def __init__(self):
           super().__init__('vla_coordinator')
           
           # Publishers
           self.action_plan_pub = self.create_publisher(String, 'action_plan', 10)
           self.velocity_pub = self.create_publisher(Twist, 'cmd_vel', 10)
           self.status_pub = self.create_publisher(String, 'vla_status', 10)
           
           # Subscriptions
           self.voice_sub = self.create_subscription(
               String, 'voice_commands', self.voice_callback, 10)
           self.image_sub = self.create_subscription(
               Image, 'camera/image_raw', self.image_callback, 10)
           self.plan_sub = self.create_subscription(
               String, 'action_plan', self.plan_callback, 10)
           self.validation_sub = self.create_subscription(
               Bool, 'plan_validated', self.validation_callback, 10)
           
           # CV Bridge for image processing
           self.cv_bridge = CvBridge()
           
           # VLA system state
           self.current_image = None
           self.last_command = ""
           self.current_plan = []
           self.plan_validated = False
           self.system_busy = False
           
           # Image processing queue for background processing
           self.image_queue = queue.Queue(maxsize=2)
           self.image_thread = threading.Thread(target=self.process_images, daemon=True)
           self.image_thread.start()
           
           # Object detection simulation (in real system, this would be a perception node)
           self.simulated_objects = {
               'cup': [(100, 100), (150, 150)],
               'book': [(300, 200), (400, 250)],
               'phone': [(200, 300), (250, 350)]
           }
           
           self.get_logger().info('VLA Coordinator node started')

       def voice_callback(self, msg):
           """Handle voice commands and initiate VLA processing"""
           command = msg.data
           self.get_logger().info(f'Received voice command: "{command}"')
           
           # Update status
           status_msg = String()
           status_msg.data = f"RECEIVED_COMMAND|{command}"
           self.status_pub.publish(status_msg)
           
           # Process the command using VLA
           self.process_vla_command(command)

       def image_callback(self, msg):
           """Handle incoming images"""
           try:
               # Convert ROS image to OpenCV
               cv_image = self.cv_bridge.imgmsg_to_cv2(msg, "bgr8")
               self.current_image = cv_image
               
               # Add to processing queue if not full
               if not self.image_queue.full():
                   self.image_queue.put(cv_image)
           except Exception as e:
               self.get_logger().error(f'Error processing image: {e}')

       def plan_callback(self, msg):
           """Handle incoming action plans"""
           try:
               plan = json.loads(msg.data)
               self.current_plan = plan
               self.get_logger().info(f'Received plan with {len(plan)} steps')
           except json.JSONDecodeError:
               self.get_logger().error('Invalid JSON in plan message')

       def validation_callback(self, msg):
           """Handle plan validation results"""
           self.plan_validated = msg.data
           self.get_logger().info(f'Plan validation: {msg.data}')
           
           # If plan is validated, start execution
           if msg.data and self.current_plan:
               self.execute_plan(self.current_plan)

       def process_vla_command(self, command: str):
           """Process a voice command through the VLA pipeline"""
           if self.system_busy:
               self.get_logger().warn('System busy, ignoring command')
               return
           
           self.system_busy = True
           self.last_command = command
           
           # Update status
           status_msg = String()
           status_msg.data = "PROCESSING_VLA_PIPELINE"
           self.status_pub.publish(status_msg)
           
           # Step 1: Understand the command (Language component)
           intent, entities = self.process_language(command)
           
           # Step 2: Analyze the visual scene (Vision component)
           if self.current_image is not None:
               vision_data = self.process_vision(self.current_image, entities)
           else:
               vision_data = {}
               self.get_logger().warn('No current image available for vision processing')
           
           # Step 3: Generate action plan (Action component)
           action_plan = self.generate_action_plan(intent, entities, vision_data)
           
           # Step 4: Publish the action plan
           if action_plan:
               plan_msg = String()
               plan_msg.data = json.dumps(action_plan)
               self.action_plan_pub.publish(plan_msg)
               self.get_logger().info(f'Generated and published action plan with {len(action_plan)} steps')
           else:
               self.get_logger().error('Failed to generate action plan')
               self.system_busy = False

       def process_language(self, command: str) -> tuple:
           """Process the natural language command"""
           command_lower = command.lower()
           
           # Simple intent classification
           if any(word in command_lower for word in ['clean', 'tidy', 'organize']):
               intent = 'clean_room'
           elif any(word in command_lower for word in ['find', 'look for', 'locate', 'where is']):
               intent = 'find_object'
           elif any(word in command_lower for word in ['bring', 'deliver', 'fetch', 'get']):
               intent = 'fetch_object'
           elif any(word in command_lower for word in ['go to', 'navigate to', 'move to']):
               intent = 'navigate_to_location'
           elif any(word in command_lower for word in ['describe', 'what do you see', 'tell me about']):
               intent = 'describe_scene'
           else:
               intent = 'unknown'
           
           # Extract entities (objects, locations)
           entities = {
               'objects': [],
               'locations': []
           }
           
           # Simple object extraction
           known_objects = ['cup', 'book', 'phone', 'keys', 'glasses', 'apple', 'banana']
           for obj in known_objects:
               if obj in command_lower:
                   entities['objects'].append(obj)
           
           # Simple location extraction
           known_locations = ['kitchen', 'living room', 'bedroom', 'office', 'dining room']
           for loc in known_locations:
               if loc in command_lower:
                   entities['locations'].append(loc)
           
           self.get_logger().info(f'Parsed intent: {intent}, entities: {entities}')
           return intent, entities

       def process_vision(self, image: np.ndarray, entities: Dict) -> Dict:
           """Process the visual scene and return relevant information"""
           # In this simulation, we'll use the simulated objects
           # In a real system, this would be object detection, segmentation, etc.
           
           vision_data = {
               'detected_objects': [],
               'object_locations': {},
               'scene_description': 'A room with basic furniture'
           }
           
           # For demonstration, identify objects that match the requested entities
           for obj_name, bbox_list in self.simulated_objects.items():
               if not entities['objects'] or obj_name in entities['objects']:
                   for i, (x1, y1, x2, y2) in enumerate(bbox_list):
                       obj_info = {
                           'name': obj_name,
                           'bbox': [x1, y1, x2, y2],
                           'center': [(x1+x2)//2, (y1+y2)//2],
                           'area': (x2-x1) * (y2-y1)
                       }
                       vision_data['detected_objects'].append(obj_info)
                       vision_data['object_locations'][f'{obj_name}_{i}'] = obj_info
           
           self.get_logger().info(f'Vision processing result: found {len(vision_data["detected_objects"])} objects')
           return vision_data

       def generate_action_plan(self, intent: str, entities: Dict, vision_data: Dict) -> Optional[List[Dict]]:
           """Generate an action plan based on intent, entities, and vision data"""
           plan = []
           
           if intent == 'find_object':
               if entities['objects']:
                   target_object = entities['objects'][0]
                   # Find the object in the scene
                   for obj_info in vision_data['detected_objects']:
                       if obj_info['name'] == target_object:
                           plan.extend([
                               {
                                   'action': 'navigate_to_object',
                                   'params': {
                                       'object_name': target_object,
                                       'object_center': obj_info['center']
                                   }
                               },
                               {
                                   'action': 'look_at_object',
                                   'params': {
                                       'object_name': target_object
                                   }
                               }
                           ])
                           break
                   else:
                       # Object not found in current scene
                       plan.append({
                           'action': 'report_object_not_found',
                           'params': {
                               'object_name': target_object
                           }
                       })
               
           elif intent == 'fetch_object':
               if entities['objects']:
                   target_object = entities['objects'][0]
                   # Find the object in the scene
                   for obj_info in vision_data['detected_objects']:
                       if obj_info['name'] == target_object:
                           plan.extend([
                               {
                                   'action': 'navigate_to_object',
                                   'params': {
                                       'object_name': target_object,
                                       'object_center': obj_info['center']
                                   }
                               },
                               {
                                   'action': 'grasp_object',
                                   'params': {
                                       'object_name': target_object
                                   }
                               },
                               {
                                   'action': 'return_to_user',
                                   'params': {}
                               },
                               {
                                   'action': 'release_object',
                                   'params': {
                                       'location': 'user'
                                   }
                               }
                           ])
                           break
                   else:
                       # Object not found in current scene
                       plan.append({
                           'action': 'report_object_not_found',
                           'params': {
                               'object_name': target_object
                           }
                       })
           
           elif intent == 'navigate_to_location':
               if entities['locations']:
                   target_location = entities['locations'][0]
                   plan.append({
                       'action': 'navigate_to',
                       'params': {
                           'location': target_location
                       }
                   })
           
           elif intent == 'clean_room':
               # For cleaning, identify all movable objects and create actions to put them in place
               for obj_info in vision_data['detected_objects']:
                   obj_name = obj_info['name']
                   if obj_name in ['cup', 'book', 'phone']:  # Objects that might need organizing
                       # This is a simplified cleaning plan
                       plan.extend([
                           {
                               'action': 'navigate_to_object',
                               'params': {
                                   'object_name': obj_name,
                                   'object_center': obj_info['center']
                               }
                           },
                           {
                               'action': 'grasp_object',
                                   'params': {
                                   'object_name': obj_name
                               }
                           },
                           {
                               'action': 'navigate_to_storage',
                               'params': {
                                   'object_name': obj_name,
                                   'storage_location': 'appropriate_place'
                               }
                           },
                           {
                               'action': 'release_object',
                               'params': {
                                   'location': 'storage'
                               }
                           }
                       ])
           
           elif intent == 'describe_scene':
               # Simply report what was seen
               plan.append({
                   'action': 'describe_scene',
                   'params': {
                       'objects': [obj['name'] for obj in vision_data['detected_objects']],
                       'count': len(vision_data['detected_objects'])
                   }
               })
           
           # If no specific plan was generated, create a default response
           if not plan:
               plan.append({
                   'action': 'unknown_command',
                   'params': {
                       'original_command': self.last_command
                   }
               })
           
           return plan

       def process_images(self):
           """Process images in a background thread"""
           while True:
               try:
                   # Get an image from the queue
                   image = self.image_queue.get(timeout=1.0)
                   
                   # Process the image (in this simulation, just store it)
                   # In a real system, this would run object detection, etc.
                   self.get_logger().debug('Processed image in background thread')
                   
                   # Mark task as done
                   self.image_queue.task_done()
                   
               except queue.Empty:
                   continue
               except Exception as e:
                   self.get_logger().error(f'Error in image processing thread: {e}')

       def execute_plan(self, plan: List[Dict]):
           """Execute the action plan"""
           self.get_logger().info(f'Executing plan with {len(plan)} steps')
           
           for i, step in enumerate(plan):
               action = step.get('action', '')
               params = step.get('params', {})
               
               self.get_logger().info(f'Executing step {i+1}/{len(plan)}: {action}')
               
               # Update status
               status_msg = String()
               status_msg.data = f"EXECUTING_STEP|{action}|{i+1}/{len(plan)}"
               self.status_pub.publish(status_msg)
               
               # Execute the action
               self.execute_action(action, params)
               
               # Small delay between actions for demonstration
               self.get_clock().sleep_for(rclpy.time.Duration(seconds=1))
           
           # Plan execution complete
           self.get_logger().info('Plan execution completed')
           status_msg = String()
           status_msg.data = "PLAN_EXECUTION_COMPLETED"
           self.status_pub.publish(status_msg)
           self.system_busy = False

       def execute_action(self, action: str, params: Dict):
           """Execute a specific action"""
           if action == 'navigate_to_object':
               obj_name = params.get('object_name', 'unknown')
               center = params.get('object_center', [0, 0])
               self.get_logger().info(f'Navigating to {obj_name} at center {center}')
               
               # Publish velocity command to move toward the object
               vel_msg = Twist()
               vel_msg.linear.x = 0.3  # Move forward
               self.velocity_pub.publish(vel_msg)
               
           elif action == 'grasp_object':
               obj_name = params.get('object_name', 'unknown')
               self.get_logger().info(f'Attempting to grasp {obj_name}')
               
               # Stop the robot
               vel_msg = Twist()
               self.velocity_pub.publish(vel_msg)
               
           elif action == 'navigate_to':
               location = params.get('location', 'unknown')
               self.get_logger().info(f'Navigating to {location}')
               
               # Publish velocity command (simplified)
               vel_msg = Twist()
               vel_msg.linear.x = 0.5
               self.velocity_pub.publish(vel_msg)
               
           elif action == 'return_to_user':
               self.get_logger().info('Returning to user location')
               # Turn around and move back
               vel_msg = Twist()
               vel_msg.angular.z = 1.0  # Turn around
               self.velocity_pub.publish(vel_msg)
               self.get_clock().sleep_for(rclpy.time.Duration(seconds=2))
               
               vel_msg.angular.z = 0.0
               vel_msg.linear.x = 0.3
               self.velocity_pub.publish(vel_msg)
               
           elif action == 'describe_scene':
               objects = params.get('objects', [])
               count = params.get('count', 0)
               description = f"I see {count} objects: {', '.join(objects)}" if objects else "I don't see any recognized objects"
               self.get_logger().info(f'Scene description: {description}')
               
           # Add more action implementations as needed


   def main(args=None):
       rclpy.init(args=args)
       coordinator = VLACoordinator()
       
       try:
           rclpy.spin(coordinator)
       except KeyboardInterrupt:
           pass
       finally:
           coordinator.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

### Task 3: Create a Conversational Agent Node

1. Create a conversational agent node (`conversational_agent.py`):
   ```python
   import rclpy
   from rclpy.node import Node
   from std_msgs.msg import String
   import json
   import re
   from typing import Dict, List
   try:
       import openai
       OPENAI_AVAILABLE = True
   except ImportError:
       OPENAI_AVAILABLE = False
       print("OpenAI library not available. Using mock responses.")


   class ConversationalAgent(Node):

       def __init__(self):
           super().__init__('conversational_agent')
           
           # Publishers
           self.response_pub = self.create_publisher(String, 'robot_responses', 10)
           self.status_pub = self.create_publisher(String, 'conversation_status', 10)
           
           # Subscriptions
           self.voice_sub = self.create_subscription(
               String, 'voice_commands', self.voice_callback, 10)
           self.execution_status_sub = self.create_subscription(
               String, 'execution_commands', self.execution_status_callback, 10)
           
           # Context for conversation
           self.conversation_history = []
           self.max_history_length = 10
           
           # Robot name and personality
           self.robot_name = "Assistant"
           self.personality = {
               "name": "RoboHelper",
               "capabilities": [
                   "navigation", "object recognition", "manipulation", 
                   "conversation", "environment inspection"
               ],
               "response_style": "helpful and friendly"
           }
           
           self.get_logger().info('Conversational Agent node started')

       def voice_callback(self, msg):
           """Handle incoming voice commands and generate responses"""
           user_input = msg.data
           self.get_logger().info(f'User said: "{user_input}"')
           
           # Update status
           status_msg = String()
           status_msg.data = f"RECEIVED_USER_INPUT|{user_input}"
           self.status_pub.publish(status_msg)
           
           # Add to conversation history
           self.conversation_history.append({"role": "user", "content": user_input})
           if len(self.conversation_history) > self.max_history_length:
               self.conversation_history.pop(0)
           
           # Generate response
           response = self.generate_response(user_input)
           
           # Publish response
           response_msg = String()
           response_msg.data = response
           self.response_pub.publish(response_msg)
           
           # Add response to history
           self.conversation_history.append({"role": "assistant", "content": response})
           if len(self.conversation_history) > self.max_history_length:
               self.conversation_history.pop(0)
           
           self.get_logger().info(f'Robot responds: "{response}"')

       def execution_status_callback(self, msg):
           """Handle execution status updates for conversation"""
           status = msg.data
           
           # Extract information from status if it's a completion message
           if 'completed' in status.lower():
               # Generate a conversational update about task completion
               completion_msg = self.generate_completion_response(status)
               
               response_msg = String()
               response_msg.data = completion_msg
               self.response_pub.publish(response_msg)
               
               # Add to conversation history
               self.conversation_history.append({"role": "assistant", "content": completion_msg})
               if len(self.conversation_history) > self.max_history_length:
                   self.conversation_history.pop(0)
               
               self.get_logger().info(f'Execution update: "{completion_msg}"')

       def generate_response(self, user_input: str) -> str:
           """Generate a response to the user's input"""
           user_input_lower = user_input.lower()
           
           # Handle greetings
           if any(greeting in user_input_lower for greeting in ['hello', 'hi', 'hey', 'greetings']):
               return f"Hello! I'm {self.personality['name']}, your helpful robotic assistant. How can I assist you today?"
           
           # Handle questions about capabilities
           elif any(phrase in user_input_lower for phrase in ['what can you do', 'what are you capable of', 'help', 'assist']):
               capabilities_str = ", ".join(self.personality['capabilities'])
               return f"I can help with {capabilities_str}. What would you like me to do?"
           
           # Handle questions about itself
           elif 'what is your name' in user_input_lower or 'who are you' in user_input_lower:
               return f"I'm {self.personality['name']}, a robotic assistant designed to help with navigation, object handling, and conversation."
           
           # Handle simple commands that could be processed by VLA system
           elif any(cmd in user_input_lower for cmd in ['go to', 'navigate to', 'move to', 'find', 'look for', 'bring', 'get']):
               # Acknowledge the command - the VLA system will handle execution
               return f"I understand you want me to perform a task. My Vision-Language-Action system is processing your request: '{user_input}'. Please wait a moment."
           
           # Handle questions about environment
           elif 'what do you see' in user_input_lower or 'describe scene' in user_input_lower:
               # This would ideally come from the vision system
               return "I'm currently analyzing my environment. I can identify objects like cups, books, and phones, and navigate to different locations in the room."
           
           # Handle general questions (simulated with LLM)
           else:
               # Simulated response using pattern matching or mock LLM
               # In a real implementation, you would call an LLM here
               return self.mock_llm_response(user_input)

       def mock_llm_response(self, user_input: str) -> str:
           """Generate a response simulating an LLM"""
           # This is a simplified simulation of what an LLM might return
           # In reality, you would make an actual LLM API call
           
           if '?' in user_input:
               # It's a question, try to answer
               if 'weather' in user_input.lower():
                   return "I don't have access to current weather information, but I can help you with indoor tasks."
               elif 'time' in user_input.lower():
                   from datetime import datetime
                   current_time = datetime.now().strftime("%H:%M")
                   return f"The current time is {current_time}."
               elif 'your purpose' in user_input.lower():
                   return "My purpose is to assist you with various tasks like navigating spaces, identifying and manipulating objects, and having natural conversations."
               else:
                   # Generic response for questions
                   return "That's an interesting question. I'm designed to help you with tasks in your environment. You can ask me to navigate somewhere, find an object, or assist with other activities."
           else:
               # It's a statement or command
               if 'thank' in user_input.lower():
                   return "You're welcome! Is there anything else I can help you with?"
               elif 'please' in user_input.lower() or 'could you' in user_input.lower():
                   return "I'd be happy to help! My systems are processing your request now."
               else:
                   return "I understand. If you'd like me to perform a specific task, please let me know what you'd like me to do."
           
           # Default response
           return "I'm here to help. You can ask me to navigate somewhere, find an object, or assist with other tasks."

       def generate_completion_response(self, status: str) -> str:
           """Generate a conversational response for task completion"""
           if 'navigation' in status.lower():
               return "I've completed the navigation task. I'm now at the requested location."
           elif 'grasp' in status.lower() or 'pick up' in status.lower():
               return "I've successfully picked up the object. I can now move it to the desired location."
           elif 'clean' in status.lower():
               return "I've finished cleaning the area. The space is now more organized."
           elif 'inspection' in status.lower() or 'tour' in status.lower():
               return "I've completed the inspection. I've observed the area and gathered information about the objects present."
           else:
               return "I've completed the requested task. How else can I assist you?"


   def main(args=None):
       rclpy.init(args=args)
       agent = ConversationalAgent()
       
       try:
           rclpy.spin(agent)
       except KeyboardInterrupt:
           pass
       finally:
           agent.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

### Task 4: Update setup.py

1. Update the setup.py file:
   ```python
   from setuptools import find_packages, setup

   package_name = 'vla_integration_exercises'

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
       description='Examples of VLA (Vision-Language-Action) integration in ROS 2',
       license='Apache-2.0',
       tests_require=['pytest'],
       entry_points={
           'console_scripts': [
               'vla_coordinator = vla_integration_exercises.vla_coordinator:main',
               'conversational_agent = vla_integration_exercises.conversational_agent:main',
           ],
       },
   )
   ```

### Task 5: Create a Complete VLA System Launcher

1. Create a comprehensive launch file (`launch/vla_complete_system.launch.py`):
   ```python
   from launch import LaunchDescription
   from launch.actions import DeclareLaunchArgument
   from launch.conditions import IfCondition
   from launch.substitutions import LaunchConfiguration
   from launch_ros.actions import Node
   from ament_index_python.packages import get_package_share_directory
   import os


   def generate_launch_description():
       # Launch configuration
       use_gui = LaunchConfiguration('use_gui')
       use_gui_arg = DeclareLaunchArgument(
           'use_gui',
           default_value='true',
           description='Whether to launch visualization nodes'
       )
       
       # VLA Coordinator node
       vla_coordinator = Node(
           package='vla_integration_exercises',
           executable='vla_coordinator',
           name='vla_coordinator',
           output='screen',
           parameters=[
               # Add parameters for the VLA system here if needed
           ]
       )
       
       # Conversational Agent node
       conversational_agent = Node(
           package='vla_integration_exercises',
           executable='conversational_agent',
           name='conversational_agent',
           output='screen'
       )
       
       # Cognitive planner (from previous exercise)
       cognitive_planner = Node(
           package='cognitive_planning_exercises',
           executable='cognitive_planner',
           name='cognitive_planner',
           output='screen'
       )
       
       # Plan validator (from previous exercise)
       plan_validator = Node(
           package='cognitive_planning_exercises',
           executable='plan_validator',
           name='plan_validator',
           output='screen'
       )
       
       # Execution monitor (from previous exercise)
       execution_monitor = Node(
           package='cognitive_planning_exercises',
           executable='execution_monitor',
           name='execution_monitor',
           output='screen'
       )
       
       # Advanced voice processor (from Module 4 Exercise 1)
       advanced_voice_processor = Node(
           package='voice_commands_exercises',
           executable='advanced_voice_processor',
           name='advanced_voice_processor',
           output='screen'
       )
       
       # Robot simulator (from Module 4 Exercise 1)
       robot_simulator = Node(
           package='voice_commands_exercises',
           executable='robot_simulator',
           name='robot_simulator',
           output='screen'
       )
       
       # Optionally, add visualization node if GUI is enabled
       visualization_node = Node(
           package='vla_integration_exercises',
           executable='plan_visualizer',  # From previous exercise
           name='vla_visualizer',
           output='screen',
           condition=IfCondition(use_gui)
       )
       
       # Camera simulator (to provide image data for vision component)
       camera_simulator = Node(
           package='image_tools',
           executable='cam2image',
           name='camera_simulator',
           output='screen',
           parameters=[
               {'width': 640},
               {'height': 480},
               {'frequency': 30.0},
           ]
       )

       return LaunchDescription([
           use_gui_arg,
           vla_coordinator,
           conversational_agent,
           cognitive_planner,
           plan_validator,
           execution_monitor,
           advanced_voice_processor,
           robot_simulator,
           visualization_node,
           camera_simulator,
       ])
   ```

### Task 6: Create a System Monitor Node

1. Create a system monitor node (`system_monitor.py`):
   ```python
   import rclpy
   from rclpy.node import Node
   from std_msgs.msg import String, Bool
   from sensor_msgs.msg import Image
   import time
   from collections import deque


   class SystemMonitor(Node):

       def __init__(self):
           super().__init__('system_monitor')
           
           # Subscriptions to monitor all system components
           self.vla_status_sub = self.create_subscription(
               String, 'vla_status', self.vla_status_callback, 10)
           self.voice_status_sub = self.create_subscription(
               String, 'voice_status', self.voice_status_callback, 10)
           self.planner_status_sub = self.create_subscription(
               String, 'planner_status', self.planner_status_callback, 10)
           self.monitor_status_sub = self.create_subscription(
               String, 'monitor_status', self.monitor_status_callback, 10)
           self.conversation_status_sub = self.create_subscription(
               String, 'conversation_status', self.conversation_status_callback, 10)
           
           # Publisher for overall system status
           self.system_status_pub = self.create_publisher(String, 'system_status', 10)
           
           # Track component statuses
           self.component_statuses = {
               'vla_coordinator': {'status': 'UNKNOWN', 'timestamp': 0},
               'voice_processor': {'status': 'UNKNOWN', 'timestamp': 0},
               'cognitive_planner': {'status': 'UNKNOWN', 'timestamp': 0},
               'execution_monitor': {'status': 'UNKNOWN', 'timestamp': 0},
               'conversational_agent': {'status': 'UNKNOWN', 'timestamp': 0}
           }
           
           # Status history for diagnostics
           self.status_history = deque(maxlen=50)
           
           # Timer for periodic system status updates
           self.status_timer = self.create_timer(2.0, self.update_system_status)
           
           self.get_logger().info('System Monitor node started')

       def vla_status_callback(self, msg):
           status_parts = msg.data.split('|')
           status_type = status_parts[0] if status_parts else 'UNKNOWN'
           self.component_statuses['vla_coordinator'] = {
               'status': status_type,
               'timestamp': time.time()
           }
           self.status_history.append(('vla_coordinator', msg.data))

       def voice_status_callback(self, msg):
           status_parts = msg.data.split('|')
           status_type = status_parts[0] if status_parts else 'UNKNOWN'
           self.component_statuses['voice_processor'] = {
               'status': status_type,
               'timestamp': time.time()
           }
           self.status_history.append(('voice_processor', msg.data))

       def planner_status_callback(self, msg):
           status_parts = msg.data.split('|')
           status_type = status_parts[0] if status_parts else 'UNKNOWN'
           self.component_statuses['cognitive_planner'] = {
               'status': status_type,
               'timestamp': time.time()
           }
           self.status_history.append(('cognitive_planner', msg.data))

       def monitor_status_callback(self, msg):
           status_parts = msg.data.split('|')
           status_type = status_parts[0] if status_parts else 'UNKNOWN'
           self.component_statuses['execution_monitor'] = {
               'status': status_type,
               'timestamp': time.time()
           }
           self.status_history.append(('execution_monitor', msg.data))

       def conversation_status_callback(self, msg):
           status_parts = msg.data.split('|')
           status_type = status_parts[0] if status_parts else 'UNKNOWN'
           self.component_statuses['conversational_agent'] = {
               'status': status_type,
               'timestamp': time.time()
           }
           self.status_history.append(('conversational_agent', msg.data))

       def update_system_status(self):
           """Update and publish overall system status"""
           # Calculate system health
           active_components = sum(1 for comp in self.component_statuses.values() 
                                 if 'RUNNING' in comp['status'] or 
                                 'EXECUTING' in comp['status'] or
                                 'LISTENING' in comp['status'])
           
           total_components = len(self.component_statuses)
           system_health = f"{active_components}/{total_components} components active"
           
           # Determine overall system status
           overall_status = "OPERATIONAL"
           if active_components < total_components * 0.7:  # Less than 70% active
               overall_status = "DEGRADED"
           elif active_components == 0:
               overall_status = "OFFLINE"
           
           # Create system status message
           status_msg = String()
           status_msg.data = f"SYSTEM|{overall_status}|{system_health}|{time.time()}"
           self.system_status_pub.publish(status_msg)
           
           self.get_logger().info(f'System Status: {overall_status} - {system_health}')
           
           # Log any recent changes
           if len(self.status_history) > 10:  # Only log if we have significant history
               recent_events = list(self.status_history)[-5:]  # Last 5 events
               for comp, status in recent_events:
                   self.get_logger().debug(f'  {comp}: {status}')

       def get_system_diagnostics(self):
           """Return a diagnostic summary of the system"""
           diag_info = {
               'timestamp': time.time(),
               'components': dict(self.component_statuses),
               'recent_events': list(self.status_history)[-10:],  # Last 10 events
               'summary': {
                   'total_components': len(self.component_statuses),
                   'active_components': sum(1 for c in self.component_statuses.values() 
                                          if 'RUNNING' in c['status']),
                   'system_health': 'OK' if all('UNKNOWN' not in c['status'] for c in self.component_statuses.values()) else 'ISSUES_DETECTED'
               }
           }
           return diag_info


   def main(args=None):
       rclpy.init(args=args)
       monitor = SystemMonitor()
       
       try:
           rclpy.spin(monitor)
       except KeyboardInterrupt:
           # Print final diagnostics
           diag = monitor.get_system_diagnostics()
           monitor.get_logger().info(f"Final system diagnostics: {diag['summary']}")
       finally:
           monitor.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

2. Add the system monitor to setup.py:
   ```python
   entry_points={
       'console_scripts': [
           'vla_coordinator = vla_integration_exercises.vla_coordinator:main',
           'conversational_agent = vla_integration_exercises.conversational_agent:main',
           'system_monitor = vla_integration_exercises.system_monitor:main',
       ],
   },
   ```

### Task 7: Build and Test the Complete VLA System

1. Build your package:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select vla_integration_exercises
   source install/setup.bash
   ```

2. Before running the complete system, let's create a test script for demonstration:

1. Create a test script (`test_vla_system.py`):
   ```python
   import rclpy
   from rclpy.node import Node
   from std_msgs.msg import String
   import time


   class VLATestGenerator(Node):

       def __init__(self):
           super().__init__('vla_test_generator')
           
           # Publisher for test voice commands
           self.voice_publisher = self.create_publisher(String, 'voice_commands', 10)
           
           # Timer to send test commands
           self.timer = self.create_timer(8.0, self.send_test_command)
           self.command_index = 0
           
           self.test_commands = [
               "I need help finding my book",
               "Can you navigate to the kitchen?",
               "Please bring me the red cup",
               "What do you see in this room?",
               "Go clean the living room",
               "Take me on a tour of the house",
               "Find the keys and bring them to me"
           ]
           
           self.get_logger().info('VLA Test Generator node started')

       def send_test_command(self):
           if self.command_index < len(self.test_commands):
               command = self.test_commands[self.command_index]
               self.get_logger().info(f'Sending test command: {command}')
               
               msg = String()
               msg.data = command
               self.voice_publisher.publish(msg)
               
               self.command_index += 1
           else:
               self.get_logger().info('All test commands sent')
               # Cancel the timer after all commands are sent
               self.timer.cancel()


   def main(args=None):
       rclpy.init(args=args)
       tester = VLATestGenerator()
       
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

2. Add the test generator to setup.py:
   ```python
   entry_points={
       'console_scripts': [
           'vla_coordinator = vla_integration_exercises.vla_coordinator:main',
           'conversational_agent = vla_integration_exercises.conversational_agent:main',
           'system_monitor = vla_integration_exercises.system_monitor:main',
           'vla_test_generator = vla_integration_exercises.test_vla_system:main',
       ],
   },
   ```

3. Rebuild and test:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select vla_integration_exercises
   source install/setup.bash
   
   # Terminal 1: Run the complete VLA system
   ros2 launch vla_integration_exercises vla_complete_system.launch.py
   
   # Terminal 2: Run the system monitor
   ros2 run vla_integration_exercises system_monitor
   
   # Terminal 3: Run the test generator to send commands
   ros2 run vla_integration_exercises vla_test_generator
   ```

### Task 8: Create a Final Integration Report

1. Create a summary document (`vla_integration_summary.md`):
   ```markdown
   # Vision-Language-Action (VLA) Integration Summary

   ## System Overview

   This project implements a complete Vision-Language-Action (VLA) system using the ROS 2 framework. The integration combines:

   1. **Vision Component**: Processes camera images to identify objects and understand the environment
   2. **Language Component**: Processes natural language commands and generates natural responses
   3. **Action Component**: Executes robot actions based on planned sequences

   ## Architecture

   The system is composed of several interconnected ROS 2 nodes:

   - **VLA Coordinator**: Central node that integrates vision, language, and action components
   - **Conversational Agent**: Handles natural language processing and generation
   - **Cognitive Planner**: Generates action plans based on high-level commands
   - **Plan Validator**: Validates plans for safety and feasibility
   - **Execution Monitor**: Monitors and controls plan execution
   - **System Monitor**: Provides overall system status and diagnostics

   ## Key Features

   - Natural language command processing
   - Object detection and scene understanding
   - Safe action planning and validation
   - Execution monitoring with feedback
   - Conversational responses
   - System health monitoring

   ## Data Flow

   1. Voice commands are received and processed by the conversational agent
   2. Commands are translated into vision queries and action requirements
   3. Visual scene analysis provides context for action planning
   4. Cognitive planner generates a sequence of robot actions
   5. Plan validator checks for safety and feasibility
   6. Execution monitor controls the execution of the action sequence
   7. System monitor tracks the health of all components

   ## Performance Considerations

   - Real-time processing of visual and linguistic inputs
   - Efficient plan validation to ensure safety
   - Robust error handling and recovery
   - Scalable architecture for adding new capabilities

   ## Future Improvements

   - Integration with more sophisticated perception models
   - Better language understanding with context awareness
   - More detailed environmental modeling
   - Enhanced safety validation with physics simulation
   - Learning from execution outcomes to improve future planning
   ```

## Assessment

Complete the following to verify your understanding:

1. Integrate your VLA system with a real robot (physical or simulated)
2. Implement vision-language models (e.g., CLIP, etc.) for better scene understanding
3. Add multimodal feedback to confirm understanding of commands
4. Create a comprehensive test suite for the entire VLA pipeline
5. Document the system architecture and evaluate its performance

## Resources

- [Vision-Language Models in Robotics](https://arxiv.org/abs/2206.04625)
- [ROS 2 for Complex Robotic Systems](https://docs.ros.org/en/humble/The-ROS2-Project/Concepts.html)
- [Multimodal Learning for Robotics](https://ieeexplore.ieee.org/document/9105563)
- [Conversational AI for Robotics](https://link.springer.com/article/10.1007/s12369-020-00668-3)