# Cognitive Planning Exercise

## Objective

In this exercise, you will implement cognitive planning using Large Language Models (LLMs) to decompose natural language commands into sequences of robot actions, validate plans for safety and feasibility, and integrate planning with robot execution.

## Prerequisites

- Completed Modules 1-3
- ROS 2 Humble Hawksbill installed
- Access to an LLM API (OpenAI, Hugging Face, or local model)
- Python with LLM integration capabilities

## Tasks

### Task 1: Set Up LLM Integration Environment

1. Create a new ROS 2 package for cognitive planning:
   ```bash
   cd ~/ros2_ws/src
   ros2 pkg create --build-type ament_python cognitive_planning_exercises
   cd cognitive_planning_exercises
   ```

2. Create the necessary directory structure:
   ```bash
   mkdir -p cognitive_planning_exercises/launch
   mkdir -p cognitive_planning_exercises/config
   ```

3. Install required dependencies:
   ```bash
   pip3 install openai transformers torch numpy
   ```

### Task 2: Create a Cognitive Planner Node

1. Create a cognitive planner node (`cognitive_planner.py`):
   ```python
   import rclpy
   from rclpy.node import Node
   from std_msgs.msg import String
   from std_msgs.msg import Bool
   import json
   import time
   import re
   from typing import List, Dict, Any, Optional
   try:
       import openai
       OPENAI_AVAILABLE = True
   except ImportError:
       OPENAI_AVAILABLE = False
       print("OpenAI library not available. Using mock LLM.")


   class CognitivePlanner(Node):

       def __init__(self):
           super().__init__('cognitive_planner')
           
           # Subscription to voice commands
           self.command_sub = self.create_subscription(
               String,
               'voice_commands',
               self.command_callback,
               10)
           
           # Publisher for action plans
           self.plan_pub = self.create_publisher(String, 'action_plan', 10)
           
           # Publisher for plan validation
           self.validation_pub = self.create_publisher(Bool, 'plan_validated', 10)
           
           # Publisher for status updates
           self.status_pub = self.create_publisher(String, 'planner_status', 10)
           
           # Robot capabilities (in real system, this would come from robot description)
           self.robot_capabilities = [
               'move_forward', 'move_backward', 
               'turn_left', 'turn_right',
               'navigate_to', 'grasp_object', 
               'release_object', 'detect_object',
               'inspect_area', 'take_photo'
           ]
           
           # Known locations and objects
           self.known_locations = {
               'kitchen': ['refrigerator', 'counter', 'sink', 'table'],
               'living_room': ['sofa', 'coffee_table', 'tv', 'bookshelf'],
               'bedroom': ['bed', 'wardrobe', 'nightstand'],
               'office': ['desk', 'chair', 'computer', 'bookshelf']
           }
           
           self.known_objects = [
               'cup', 'bottle', 'book', 'phone', 
               'keys', 'glasses', 'apple', 'banana'
           ]
           
           # LLM configuration
           if OPENAI_AVAILABLE:
               # Set your OpenAI API key here or in environment variable
               # openai.api_key = "your-api-key-here"
               pass
           
           self.get_logger().info('Cognitive Planner node started')

       def command_callback(self, msg):
           command = msg.data
           self.get_logger().info(f'Received command for planning: "{command}"')
           
           # Publish status
           status_msg = String()
           status_msg.data = f"Planning for: {command}"
           self.status_pub.publish(status_msg)
           
           # Generate action plan using LLM
           try:
               plan = self.generate_plan(command)
               if plan:
                   self.publish_plan(plan)
                   self.validate_plan(plan)
               else:
                   self.get_logger().error(f'Failed to generate plan for: {command}')
           except Exception as e:
               self.get_logger().error(f'Error in planning: {str(e)}')

       def generate_plan(self, command: str) -> Optional[List[Dict[str, Any]]]:
           """Generate an action plan for the given command using LLM"""
           
           # In a real system, we'd use an actual LLM call
           # For this exercise, we'll implement a mock LLM response
           # that simulates what an LLM might return
           
           self.get_logger().info(f'Generating plan for: {command}')
           
           # Mock LLM responses based on command patterns
           command_lower = command.lower()
           
           if 'clean room' in command_lower:
               return [
                   {"action": "inspect_area", "params": {"room": "living_room"}},
                   {"action": "navigate_to", "params": {"location": "coffee_table"}},
                   {"action": "detect_object", "params": {"type": "cup"}},
                   {"action": "grasp_object", "params": {"object": "cup"}},
                   {"action": "navigate_to", "params": {"location": "kitchen"}},
                   {"action": "release_object", "params": {"location": "dishwasher"}},
                   {"action": "navigate_to", "params": {"location": "coffee_table"}},
                   {"action": "detect_object", "params": {"type": "book"}},
                   {"action": "grasp_object", "params": {"object": "book"}},
                   {"action": "navigate_to", "params": {"location": "bookshelf"}},
                   {"action": "release_object", "params": {"location": "bookshelf"}}
               ]
           
           elif 'go to' in command_lower or 'navigate to' in command_lower:
               # Extract location from command
               location = None
               for loc in self.known_locations.keys():
                   if loc in command_lower:
                       location = loc
                       break
               
               if location:
                   return [
                       {"action": "navigate_to", "params": {"location": location}}
                   ]
           
           elif 'pick up' in command_lower or 'grasp' in command_lower or 'take' in command_lower:
               # Extract object from command
               obj = None
               for known_obj in self.known_objects:
                   if known_obj in command_lower:
                       obj = known_obj
                       break
               
               if obj:
                   return [
                       {"action": "detect_object", "params": {"type": obj}},
                       {"action": "navigate_to", "params": {"object": obj}},
                       {"action": "grasp_object", "params": {"object": obj}}
                   ]
           
           elif 'inspect' in command_lower or 'check' in command_lower:
               return [
                   {"action": "inspect_area", "params": {}},
                   {"action": "take_photo", "params": {}}
               ]
           
           elif 'tour' in command_lower:
               return [
                   {"action": "navigate_to", "params": {"location": "living_room"}},
                   {"action": "inspect_area", "params": {"room": "living_room"}},
                   {"action": "navigate_to", "params": {"location": "kitchen"}},
                   {"action": "inspect_area", "params": {"room": "kitchen"}},
                   {"action": "navigate_to", "params": {"location": "bedroom"}},
                   {"action": "inspect_area", "params": {"room": "bedroom"}},
                   {"action": "navigate_to", "params": {"location": "office"}},
                   {"action": "inspect_area", "params": {"room": "office"}}
               ]
           
           # If no pattern matches, return a simple plan
           return [
               {"action": "navigate_to", "params": {"location": "living_room"}},
               {"action": "inspect_area", "params": {}}
           ]

       def publish_plan(self, plan: List[Dict[str, Any]]):
           """Publish the generated action plan"""
           plan_msg = String()
           plan_msg.data = json.dumps(plan)
           self.plan_pub.publish(plan_msg)
           
           self.get_logger().info(f'Published action plan with {len(plan)} steps')

       def validate_plan(self, plan: List[Dict[str, Any]]) -> bool:
           """Validate the plan for safety and feasibility"""
           validation_result = Bool()
           
           # Check if all actions are supported by the robot
           for step in plan:
               action = step.get('action', '')
               if action not in self.robot_capabilities:
                   self.get_logger().error(f'Plan contains unsupported action: {action}')
                   validation_result.data = False
                   self.validation_pub.publish(validation_result)
                   return False
               
               # Check for potential safety issues
               if action == 'grasp_object':
                   obj = step.get('params', {}).get('object', '')
                   # In a real system, you'd check if the object is safe to grasp
                   if obj == 'knife' or obj == 'glass':
                       self.get_logger().warn(f'Potentially unsafe to grasp: {obj}')
               
               # Check for navigation safety
               if action == 'navigate_to':
                   location = step.get('params', {}).get('location', '')
                   if location not in self.known_locations:
                       self.get_logger().warn(f'Navigating to unknown location: {location}')
           
           # If all checks pass
           validation_result.data = True
           self.validation_pub.publish(validation_result)
           
           self.get_logger().info('Plan validated successfully')
           return True


   def main(args=None):
       rclpy.init(args=args)
       planner = CognitivePlanner()
       
       try:
           rclpy.spin(planner)
       except KeyboardInterrupt:
           pass
       finally:
           planner.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

### Task 3: Create an Execution Monitor Node

1. Create an execution monitor node (`execution_monitor.py`):
   ```python
   import rclpy
   from rclpy.node import Node
   from std_msgs.msg import String, Bool
   from geometry_msgs.msg import PoseStamped
   import json
   import time
   from typing import List, Dict, Any


   class ExecutionMonitor(Node):

       def __init__(self):
           super().__init__('execution_monitor')
           
           # Subscription to action plans
           self.plan_sub = self.create_subscription(
               String,
               'action_plan',
               self.plan_callback,
               10)
           
           # Subscription to plan validation
           self.validation_sub = self.create_subscription(
               Bool,
               'plan_validated',
               self.validation_callback,
               10)
           
           # Subscriptions to robot status
           self.status_sub = self.create_subscription(
               String,
               'robot_status',
               self.robot_status_callback,
               10)
           
           # Publishers for execution commands
           self.cmd_pub = self.create_publisher(String, 'execution_commands', 10)
           self.status_pub = self.create_publisher(String, 'monitor_status', 10)
           
           # Current plan and execution state
           self.current_plan = []
           self.current_step = 0
           self.plan_validated = False
           self.robot_busy = False
           
           self.get_logger().info('Execution Monitor node started')

       def plan_callback(self, msg):
           """Handle incoming action plans"""
           try:
               plan = json.loads(msg.data)
               self.current_plan = plan
               self.current_step = 0
               self.get_logger().info(f'Received plan with {len(plan)} steps')
               
               # Wait briefly for validation, then start execution if valid
               time.sleep(0.5)  # Allow validation to process
               
               if self.plan_validated:
                   self.start_execution()
               else:
                   self.get_logger().warn('Plan not validated, not executing')
                   
           except json.JSONDecodeError:
               self.get_logger().error('Invalid JSON in plan message')

       def validation_callback(self, msg):
           """Handle plan validation status"""
           self.plan_validated = msg.data
           self.get_logger().info(f'Plan validation status: {msg.data}')

       def robot_status_callback(self, msg):
           """Handle robot status updates"""
           status = msg.data
           self.get_logger().info(f'Robot status: {status}')
           
           # Update internal state based on robot status
           if 'busy' in status.lower():
               self.robot_busy = True
           elif 'idle' in status.lower() or 'ready' in status.lower():
               self.robot_busy = False
               
               # If robot is ready and we have a plan, continue execution
               if self.current_plan and self.current_step < len(self.current_plan):
                   self.execute_next_step()

       def start_execution(self):
           """Start executing the current plan"""
           if not self.current_plan:
               self.get_logger().warn('No plan to execute')
               return
           
           self.get_logger().info('Starting plan execution')
           self.publish_status('EXECUTING_PLAN')
           
           # Execute the first step
           self.execute_next_step()

       def execute_next_step(self):
           """Execute the next step in the current plan"""
           if self.current_step >= len(self.current_plan):
               self.get_logger().info('Plan execution completed')
               self.publish_status('PLAN_COMPLETED')
               self.current_plan = []
               self.current_step = 0
               return
           
           step = self.current_plan[self.current_step]
           action = step.get('action', '')
           params = step.get('params', {})
           
           self.get_logger().info(f'Executing step {self.current_step + 1}: {action} with params {params}')
           
           # Publish command to execute the step
           cmd_msg = String()
           cmd_msg.data = json.dumps({
               'action': action,
               'params': params,
               'step': self.current_step + 1,
               'total_steps': len(self.current_plan)
           })
           self.cmd_pub.publish(cmd_msg)
           
           # Update status
           status_msg = String()
           status_msg.data = f'EXECUTING_STEP|{action}|{self.current_step + 1}/{len(self.current_plan)}'
           self.status_pub.publish(status_msg)
           
           # Move to next step (after robot completes current action)
           self.current_step += 1

       def publish_status(self, status: str):
           """Publish monitor status"""
           status_msg = String()
           status_msg.data = status
           self.status_pub.publish(status_msg)


   def main(args=None):
       rclpy.init(args=args)
       monitor = ExecutionMonitor()
       
       try:
           rclpy.spin(monitor)
       except KeyboardInterrupt:
           pass
       finally:
           monitor.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

### Task 4: Update setup.py

1. Update the setup.py file:
   ```python
   from setuptools import find_packages, setup

   package_name = 'cognitive_planning_exercises'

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
       description='Examples of cognitive planning in ROS 2',
       license='Apache-2.0',
       tests_require=['pytest'],
       entry_points={
           'console_scripts': [
               'cognitive_planner = cognitive_planning_exercises.cognitive_planner:main',
               'execution_monitor = cognitive_planning_exercises.execution_monitor:main',
           ],
       },
   )
   ```

### Task 5: Create a Cognitive Planning Launcher

1. Create a launch file (`launch/cognitive_planning_system.launch.py`):
   ```python
   from launch import LaunchDescription
   from launch_ros.actions import Node
   from ament_index_python.packages import get_package_share_directory
   import os


   def generate_launch_description():
       # Cognitive planner node
       cognitive_planner = Node(
           package='cognitive_planning_exercises',
           executable='cognitive_planner',
           name='cognitive_planner',
           output='screen',
           parameters=[
               # Add parameters for LLM configuration here if needed
           ]
       )

       # Execution monitor node
       execution_monitor = Node(
           package='cognitive_planning_exercises',
           executable='execution_monitor',
           name='execution_monitor',
           output='screen'
       )

       # Voice command processor (from previous exercise)
       voice_processor = Node(
           package='voice_commands_exercises',
           executable='advanced_voice_processor',
           name='advanced_voice_processor',
           output='screen'
       )

       # Robot simulator (from previous exercise)
       robot_simulator = Node(
           package='voice_commands_exercises',
           executable='robot_simulator',
           name='robot_simulator',
           output='screen'
       )

       return LaunchDescription([
           cognitive_planner,
           execution_monitor,
           voice_processor,
           robot_simulator,
       ])
   ```

### Task 6: Create a Plan Validator

1. Create a plan validation node (`plan_validator.py`):
   ```python
   import rclpy
   from rclpy.node import Node
   from std_msgs.msg import String, Bool
   import json
   from typing import List, Dict, Any


   class PlanValidator(Node):

       def __init__(self):
           super().__init__('plan_validator')
           
           # Subscription to action plans
           self.plan_sub = self.create_subscription(
               String,
               'action_plan',
               self.plan_callback,
               10)
           
           # Publisher for validation results
           self.validation_pub = self.create_publisher(Bool, 'plan_validated', 10)
           
           # Publisher for validation details
           self.details_pub = self.create_publisher(String, 'validation_details', 10)
           
           # Robot capabilities and constraints
           self.robot_capabilities = {
               'max_velocity': 1.0,  # m/s
               'max_angular_velocity': 1.0,  # rad/s
               'max_payload': 2.0,  # kg
               'reachable_distance': 1.5,  # m
               'navigation_safe': True
           }
           
           # Known environmental constraints
           self.environment_constraints = {
               'fragile_objects': ['glass', 'vase', 'mirror'],
               'forbidden_areas': ['restricted_zone'],
               'climbing_prohibited': True
           }
           
           self.get_logger().info('Plan Validator node started')

       def plan_callback(self, msg):
           """Validate the incoming action plan"""
           try:
               plan = json.loads(msg.data)
               is_valid, details = self.validate_plan(plan)
               
               # Publish validation result
               validation_msg = Bool()
               validation_msg.data = is_valid
               self.validation_pub.publish(validation_msg)
               
               # Publish validation details
               details_msg = String()
               details_msg.data = json.dumps({
                   'valid': is_valid,
                   'details': details,
                   'timestamp': self.get_clock().now().to_msg().sec
               })
               self.details_pub.publish(details_msg)
               
               self.get_logger().info(f'Plan validation result: {is_valid}')
               if not is_valid:
                   self.get_logger().error(f'Plan validation failed: {details}')
               
           except json.JSONDecodeError:
               self.get_logger().error('Invalid JSON in plan message')
               
               # Invalid JSON is definitely invalid plan
               validation_msg = Bool()
               validation_msg.data = False
               self.validation_pub.publish(validation_msg)

       def validate_plan(self, plan: List[Dict[str, Any]]) -> tuple:
           """Validate the action plan and return (is_valid, details)"""
           if not plan:
               return False, "Plan is empty"
           
           # Check each action in the plan
           for i, step in enumerate(plan):
               action = step.get('action', '')
               params = step.get('params', {})
               
               # Validate action type
               if not action:
                   return False, f"Step {i+1}: Action is missing"
               
               # Validate action parameters
               if action == 'grasp_object':
                   obj = params.get('object', '')
                   if not obj:
                       return False, f"Step {i+1}: Grasp action missing object parameter"
                   
                   # Check if object is fragile
                   if obj in self.environment_constraints['fragile_objects']:
                       return False, f"Step {i+1}: Cannot grasp fragile object '{obj}' without special handling"
                   
                   # Check payload constraint
                   if params.get('weight', 0) > self.robot_capabilities['max_payload']:
                       return False, f"Step {i+1}: Object too heavy to grasp"
               
               elif action == 'navigate_to':
                   location = params.get('location', '')
                   if not location:
                       # If no location, check if object is specified
                       obj = params.get('object', '')
                       if not obj:
                           return False, f"Step {i+1}: Navigation action missing location and object parameters"
                   
                   # Check if location is forbidden
                   if location in self.environment_constraints['forbidden_areas']:
                       return False, f"Step {i+1}: Cannot navigate to forbidden area '{location}'"
               
               elif action == 'move_forward' or action == 'move_backward':
                   distance = params.get('distance', 1.0)  # Default to 1m if not specified
                   if distance > 10.0:  # Arbitrary max distance check
                       return False, f"Step {i+1}: Movement distance too large ({distance}m)"
               
               elif action == 'turn_left' or action == 'turn_right':
                   angle = params.get('angle', 90.0)  # Default to 90 degrees
                   if angle > 180.0:  # Max 180 degree turns
                       return False, f"Step {i+1}: Turn angle too large ({angle} degrees)"
               
               # Add more action-specific validations as needed
           
           # Additional plan-wide validations
           total_steps = len(plan)
           if total_steps > 100:  # Arbitrary limit to prevent extremely long plans
               return False, f"Plan too long ({total_steps} steps), exceeds limit"
           
           # Check for potential infinite loops
           action_counts = {}
           for step in plan:
               action = step.get('action', '')
               action_counts[action] = action_counts.get(action, 0) + 1
               
               # If any action appears more than 10 times, flag potential loop
               if action_counts[action] > 10:
                   return False, f"Potential infinite loop detected: action '{action}' appears {action_counts[action]} times"
           
           return True, f"Plan with {len(plan)} steps is valid"


   def main(args=None):
       rclpy.init(args=args)
       validator = PlanValidator()
       
       try:
           rclpy.spin(validator)
       except KeyboardInterrupt:
           pass
       finally:
           validator.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

2. Add the validator to setup.py:
   ```python
   entry_points={
       'console_scripts': [
           'cognitive_planner = cognitive_planning_exercises.cognitive_planner:main',
           'execution_monitor = cognitive_planning_exercises.execution_monitor:main',
           'plan_validator = cognitive_planning_exercises.plan_validator:main',
       ],
   },
   ```

### Task 7: Build and Test the Cognitive Planning System

1. Build your package:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select cognitive_planning_exercises
   source install/setup.bash
   ```

2. Run the cognitive planning system:
   ```bash
   ros2 launch cognitive_planning_exercises cognitive_planning_system.launch.py
   ```

3. In another terminal, send test commands using the voice command tester from the previous exercise:
   ```bash
   ros2 run voice_commands_exercises voice_command_tester
   ```

4. Monitor the action plans being generated:
   ```bash
   ros2 topic echo /action_plan
   ```

5. Monitor validation results:
   ```bash
   ros2 topic echo /plan_validated
   ```

### Task 8: Create a Plan Visualization Tool

1. Create a script (`visualize_plans.py`) to visualize action plans:
   ```python
   import rclpy
   from rclpy.node import Node
   from std_msgs.msg import String
   import json
   import matplotlib.pyplot as plt
   import matplotlib.patches as patches
   import numpy as np
   from typing import List, Dict, Any


   class PlanVisualizer(Node):

       def __init__(self):
           super().__init__('plan_visualizer')
           
           # Subscription to action plans
           self.plan_sub = self.create_subscription(
               String,
               'action_plan',
               self.plan_callback,
               10)
           
           # Store visualization data
           self.plans = []
           self.max_plans_to_show = 5
           
           self.get_logger().info('Plan Visualizer node started')

       def plan_callback(self, msg):
           """Handle incoming action plans for visualization"""
           try:
               plan = json.loads(msg.data)
               self.plans.append(plan)
               
               # Keep only recent plans
               if len(self.plans) > self.max_plans_to_show:
                   self.plans.pop(0)
               
               self.get_logger().info(f'Received plan for visualization ({len(plan)} steps)')
               
               # Visualize the plan
               self.visualize_current_plan(plan)
               
           except json.JSONDecodeError:
               self.get_logger().error('Invalid JSON in plan message')

       def visualize_current_plan(self, plan: List[Dict[str, Any]]):
           """Visualize the current action plan"""
           if not plan:
               return
           
           # Create a figure for visualization
           fig, ax = plt.subplots(figsize=(12, 8))
           
           # Define a simple map layout (this would come from a real map in a real system)
           ax.set_xlim(-5, 5)
           ax.set_ylim(-5, 5)
           ax.set_xlabel('X (m)')
           ax.set_ylabel('Y (m)')
           ax.set_title('Robot Action Plan Visualization')
           ax.grid(True)
           
           # Add some rooms/areas to the map
           rooms = {
               'Kitchen': (-3, -3, 2, 2),      # (x, y, width, height)
               'Living Room': (1, -2, 3, 3),
               'Bedroom': (-4, 1, 2, 2),
               'Office': (2, 2, 2, 1.5)
           }
           
           for room_name, (x, y, w, h) in rooms.items():
               rect = patches.Rectangle((x, y), w, h, linewidth=1, edgecolor='gray', facecolor='lightblue', alpha=0.3)
               ax.add_patch(rect)
               ax.text(x + w/2, y + h/2, room_name, ha='center', va='center', fontsize=9)
           
           # Track robot path
           path_x = [0]  # Starting position
           path_y = [0]
           
           # Plot actions
           colors = plt.cm.viridis(np.linspace(0, 1, len(plan)))
           
           for i, step in enumerate(plan):
               action = step.get('action', '')
               params = step.get('params', {})
               
               # Simplified path planning based on action
               if action == 'navigate_to':
                   location = params.get('location', '')
                   if location.lower() == 'kitchen':
                       target_x, target_y = -2, -2
                   elif location.lower() == 'living room':
                       target_x, target_y = 2, -1
                   elif location.lower() == 'bedroom':
                       target_x, target_y = -3, 2
                   elif location.lower() == 'office':
                       target_x, target_y = 3, 2.5
                   else:
                       target_x, target_y = np.random.uniform(-4, 4), np.random.uniform(-4, 4)
                   
                   path_x.append(target_x)
                   path_y.append(target_y)
                   
                   # Draw navigation step
                   ax.annotate(f'{i+1}. Go to {location}', 
                             xy=(target_x, target_y), 
                             xytext=(target_x + 0.2, target_y + 0.2),
                             fontsize=8,
                             bbox=dict(boxstyle="round,pad=0.3", facecolor=colors[i], alpha=0.7))
               
               elif action == 'grasp_object':
                   obj_name = params.get('object', 'object')
                   # Grasp happens at the current position
                   current_x, current_y = path_x[-1], path_y[-1]
                   
                   # Draw grasp action
                   ax.plot(current_x, current_y, 'ro', markersize=10)
                   ax.annotate(f'{i+1}. Grasp {obj_name}', 
                             xy=(current_x, current_y), 
                             xytext=(current_x + 0.2, current_y + 0.2),
                             fontsize=8,
                             bbox=dict(boxstyle="round,pad=0.3", facecolor=colors[i], alpha=0.7))
               
               elif action in ['move_forward', 'move_backward', 'turn_left', 'turn_right']:
                   # For movement commands, add a small increment to path
                   current_x, current_y = path_x[-1], path_y[-1]
                   if action == 'move_forward':
                       new_x, new_y = current_x, current_y + 0.5
                   elif action == 'move_backward':
                       new_x, new_y = current_x, current_y - 0.5
                   elif action == 'turn_left':
                       new_x, new_y = current_x - 0.3, current_y
                   elif action == 'turn_right':
                       new_x, new_y = current_x + 0.3, current_y
                   
                   path_x.append(new_x)
                   path_y.append(new_y)
                   
                   ax.annotate(f'{i+1}. {action.replace("_", " ").title()}', 
                             xy=(new_x, new_y), 
                             xytext=(new_x + 0.1, new_y + 0.1),
                             fontsize=8,
                             bbox=dict(boxstyle="round,pad=0.3", facecolor=colors[i], alpha=0.7))
               
               else:
                   # For other actions, stay at current position
                   current_x, current_y = path_x[-1], path_y[-1]
                   ax.annotate(f'{i+1}. {action.replace("_", " ").title()}', 
                             xy=(current_x, current_y), 
                             xytext=(current_x + 0.2, current_y + 0.2),
                             fontsize=8,
                             bbox=dict(boxstyle="round,pad=0.3", facecolor=colors[i], alpha=0.7))
           
           # Draw the path
           ax.plot(path_x, path_y, 'b--', linewidth=2, alpha=0.7, label='Robot Path')
           ax.plot(path_x[0], path_y[0], 'go', markersize=12, label='Start')  # Start position
           ax.plot(path_x[-1], path_y[-1], 'ro', markersize=12, label='End')  # End position
           
           ax.legend()
           plt.tight_layout()
           plt.show()


   def main(args=None):
       rclpy.init(args=args)
       visualizer = PlanVisualizer()
       
       try:
           rclpy.spin(visualizer)
       except KeyboardInterrupt:
           pass
       finally:
           visualizer.destroy_node()
           rclpy.shutdown()


   if __name__ == '__main__':
       main()
   ```

2. Add the visualizer to setup.py:
   ```python
   entry_points={
       'console_scripts': [
           'cognitive_planner = cognitive_planning_exercises.cognitive_planner:main',
           'execution_monitor = cognitive_planning_exercises.execution_monitor:main',
           'plan_validator = cognitive_planning_exercises.plan_validator:main',
           'plan_visualizer = cognitive_planning_exercises.visualize_plans:main',
       ],
   },
   ```

3. Rebuild and test:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select cognitive_planning_exercises
   source install/setup.bash
   
   # Terminal 1: Run the cognitive planning system
   ros2 launch cognitive_planning_exercises cognitive_planning_system.launch.py
   
   # Terminal 2: Run the plan visualizer
   ros2 run cognitive_planning_exercises plan_visualizer
   
   # Terminal 3: Send test commands
   ros2 run voice_commands_exercises voice_command_tester
   ```

## Assessment

Complete the following to verify your understanding:

1. Implement a real LLM integration (e.g., using OpenAI API) for more sophisticated planning
2. Add semantic understanding to recognize equivalent commands ("kitchen counter" vs "counter in kitchen")
3. Create a learning component that refines plans based on execution outcomes
4. Implement plan replanning when execution fails or when the environment changes
5. Design a safety validation that prevents dangerous robot behaviors

## Resources

- [OpenAI API Documentation](https://platform.openai.com/docs/api-reference)
- [Large Language Models for Robotics](https://arxiv.org/abs/2310.08820)
- [Robot Task Planning with LLMs](https://ieeexplore.ieee.org/document/10134567)
- [Cognitive Architectures for Robotics](https://www.sciencedirect.com/science/article/pii/S0921889020303458)