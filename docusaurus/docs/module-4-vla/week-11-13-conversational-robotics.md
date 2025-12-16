---
title: Week 11-13 - Conversational Robotics and VLA Integration
sidebar_position: 2
---

# Week 11-13: Conversational Robotics and VLA Integration

## Learning Objectives

By the end of these weeks, you will:

- Implement voice recognition systems using OpenAI Whisper
- Create LLM-based cognitive planning modules
- Develop multimodal interaction systems combining vision, language, and action
- Build action sequence generators that translate language commands to robot actions
- Create conversation management systems for natural robot interaction
- Validate VLA system responses and ensure safe execution

## Introduction to Vision-Language-Action (VLA) Systems

Vision-Language-Action (VLA) systems represent the next frontier in embodied AI, enabling robots to understand and respond to natural language commands within their visual environment. These systems combine:

1. **Vision**: Understanding the environment through cameras and sensors
2. **Language**: Processing natural language commands and responses
3. **Action**: Executing physical behaviors based on language understanding

### VLA System Architecture

A typical VLA system consists of:
- Speech recognition module
- Language understanding module
- Vision perception module
- Action planning module
- Robot control interface

## Voice Recognition and Processing

### OpenAI Whisper Integration

Whisper is a robust automatic speech recognition (ASR) system that can transcribe voice commands. Here's how to integrate it with ROS 2:

```python
# ros-workspaces/module_4_vla_ws/src/vla_examples/whisper_service.py
import rclpy
from rclpy.node import Node
from std_msgs.msg import String
from sensor_msgs.msg import AudioData
import openai
import speech_recognition as sr
import tempfile
import os
import wave
import numpy as np


class WhisperService(Node):
    def __init__(self):
        super().__init__('whisper_service')
        
        # Publisher for transcribed text
        self.transcription_publisher = self.create_publisher(
            String, 'transcribed_text', 10)
        
        # Subscriber for audio data
        self.audio_subscriber = self.create_subscription(
            AudioData, 'audio_input', self.audio_callback, 10)
        
        # Initialize speech recognizer
        self.recognizer = sr.Recognizer()
        self.recognizer.energy_threshold = 400  # Adjust based on environment
        
        # Whisper API key (should be set as environment variable)
        self.whisper_api_key = os.getenv('OPENAI_API_KEY')
        if not self.whisper_api_key:
            self.get_logger().warn("OpenAI API key not found in environment variables")
        
        self.get_logger().info("Whisper service initialized")

    def audio_callback(self, msg):
        """Process incoming audio data"""
        try:
            # Create a temporary WAV file from audio data
            with tempfile.NamedTemporaryFile(suffix='.wav', delete=False) as temp_file:
                # Write audio data to temporary file
                self.write_audio_to_wav(temp_file.name, msg)
                
                # Process with Whisper
                if self.whisper_api_key:
                    transcription = self.transcribe_with_whisper_api(temp_file.name)
                else:
                    # Fallback to local recognizer (less accurate)
                    transcription = self.transcribe_locally(temp_file.name)
                
                # Clean up temporary file
                os.unlink(temp_file.name)
                
                if transcription:
                    # Publish transcription
                    trans_msg = String()
                    trans_msg.data = transcription
                    self.transcription_publisher.publish(trans_msg)
                    self.get_logger().info(f"Transcribed: {transcription}")
        
        except Exception as e:
            self.get_logger().error(f"Error processing audio: {e}")

    def write_audio_to_wav(self, filename, audio_msg):
        """Write AudioData message to WAV file"""
        # Note: This is a simplified version - actual implementation 
        # would need to handle different audio formats properly
        with wave.open(filename, 'w') as wav_file:
            # Assuming audio is 16-bit, mono, 16kHz (common for ROS)
            wav_file.setnchannels(1)
            wav_file.setsampwidth(2)  # 16-bit
            wav_file.setframerate(16000)
            wav_file.writeframes(audio_msg.data)

    def transcribe_with_whisper_api(self, audio_file_path):
        """Transcribe audio using OpenAI's Whisper API"""
        try:
            client = openai.OpenAI(api_key=self.whisper_api_key)
            
            with open(audio_file_path, "rb") as audio_file:
                transcript = client.audio.transcriptions.create(
                    model="whisper-1",
                    file=audio_file,
                    response_format="text"
                )
            
            return transcript.strip()
        
        except Exception as e:
            self.get_logger().error(f"Error with Whisper API: {e}")
            return None

    def transcribe_locally(self, audio_file_path):
        """Transcribe audio using local speech recognition (fallback)"""
        try:
            with sr.AudioFile(audio_file_path) as source:
                audio = self.recognizer.record(source)
                
            # Using Google Web Speech API as fallback (requires internet)
            text = self.recognizer.recognize_google(audio)
            return text
        
        except sr.UnknownValueError:
            self.get_logger().warn("Could not understand audio")
            return None
        except sr.RequestError as e:
            self.get_logger().error(f"Could not request results from speech recognition service; {e}")
            return None


def main(args=None):
    rclpy.init(args=args)
    whisper_service = WhisperService()
    
    try:
        rclpy.spin(whisper_service)
    except KeyboardInterrupt:
        whisper_service.get_logger().info("Whisper service interrupted by user")
    finally:
        whisper_service.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
```

### Voice Command Validation

To ensure safe operation, voice commands should be validated before execution:

```python
# ros-workspaces/module_4_vla_ws/src/vla_examples/voice_validator.py
import rclpy
from rclpy.node import Node
from std_msgs.msg import String
from std_msgs.msg import Bool


class VoiceValidator(Node):
    def __init__(self):
        super().__init__('voice_validator')
        
        # Subscriber for raw transcriptions
        self.transcription_subscriber = self.create_subscription(
            String, 'transcribed_text', self.transcription_callback, 10)
        
        # Publisher for validated commands
        self.validated_publisher = self.create_publisher(
            String, 'validated_command', 10)
        
        # Publisher for validation status
        self.status_publisher = self.create_publisher(
            Bool, 'command_valid', 10)
        
        # Define allowed commands to prevent accidental execution
        self.allowed_commands = [
            "move forward", "move backward", "turn left", "turn right",
            "stop", "go to the kitchen", "go to the living room",
            "pick up the red object", "bring me the cup",
            "dance", "wave", "sit down", "stand up"
        ]
        
        self.get_logger().info("Voice validator initialized")

    def transcription_callback(self, msg):
        """Validate incoming transcriptions"""
        command = msg.data.lower().strip()
        
        # Check if command is in allowed list
        is_valid = any(allowed_cmd in command for allowed_cmd in self.allowed_commands)
        
        # Also check for potentially dangerous commands
        dangerous_keywords = ["shutdown", "power off", "kill", "destroy", "harm"]
        has_dangerous_cmd = any(keyword in command for keyword in dangerous_keywords)
        
        if has_dangerous_cmd:
            # Explicitly block dangerous commands
            is_valid = False
        
        # Publish validation status
        status_msg = Bool()
        status_msg.data = is_valid
        self.status_publisher.publish(status_msg)
        
        if is_valid:
            # Publish validated command
            validated_msg = String()
            validated_msg.data = command
            self.validated_publisher.publish(validated_msg)
            self.get_logger().info(f"Validated command: {command}")
        else:
            self.get_logger().warn(f"Invalid command blocked: {command}")


def main(args=None):
    rclpy.init(args=args)
    validator = VoiceValidator()
    
    try:
        rclpy.spin(validator)
    except KeyboardInterrupt:
        validator.get_logger().info("Voice validator interrupted by user")
    finally:
        validator.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
```

## Cognitive Planning with LLMs

### LLM Cognitive Planning Module

The cognitive planning module interprets natural language commands and generates sequences of robot actions:

```python
# ros-workspaces/module_4_vla_ws/src/vla_examples/cognitive_planner.py
import rclpy
from rclpy.node import Node
from std_msgs.msg import String
from action_msgs.msg import GoalStatus
from geometry_msgs.msg import Pose, Point
from vla_msgs.action import NavigateToPose, ManipulateObject
from rclpy.action import ActionClient
import json
import openai


class CognitivePlanner(Node):
    def __init__(self):
        super().__init__('cognitive_planner')
        
        # Subscriber for validated commands
        self.command_subscriber = self.create_subscription(
            String, 'validated_command', self.command_callback, 10)
        
        # Publishers for action sequences
        self.action_sequence_publisher = self.create_publisher(
            String, 'action_sequence', 10)
        
        # Action clients for robot execution
        self.nav_client = ActionClient(self, NavigateToPose, 'navigate_to_pose')
        self.manip_client = ActionClient(self, ManipulateObject, 'manipulate_object')
        
        # LLM API key
        self.llm_api_key = os.getenv('OPENAI_API_KEY')
        self.llm_model = "gpt-3.5-turbo"  # or "gpt-4" if available
        
        self.get_logger().info("Cognitive planner initialized")

    def command_callback(self, msg):
        """Process validated commands and generate action sequences"""
        command = msg.data
        
        # Generate action sequence using LLM
        action_sequence = self.generate_action_sequence(command)
        
        if action_sequence:
            # Publish action sequence
            action_seq_msg = String()
            action_seq_msg.data = json.dumps(action_sequence)
            self.action_sequence_publisher.publish(action_seq_msg)
            
            # Execute the action sequence
            self.execute_action_sequence(action_sequence)
            
            self.get_logger().info(f"Planned and executing sequence for: {command}")
        else:
            self.get_logger().error(f"Failed to generate action sequence for: {command}")

    def generate_action_sequence(self, command):
        """Generate action sequence using LLM"""
        if not self.llm_api_key:
            self.get_logger().error("LLM API key not set")
            return None
            
        # Define robot capabilities in the prompt
        capabilities = """
        The robot can perform the following actions:
        1. Navigate to a named location (e.g., 'kitchen', 'living room', 'bedroom')
        2. Navigate to a specific coordinate (x, y, z)
        3. Pick up an object with a specific color or name
        4. Manipulate an object (e.g., open, close, move)
        5. Perform simple behaviors (wave, dance, sit, stand)
        6. Return to a home position
        """
        
        prompt = f"""
        {capabilities}
        
        Given the human command: "{command}"
        
        Generate a sequence of robot actions to fulfill this command.
        Return the response as a JSON array of action objects with 'action_type' and 'parameters'.
        
        Example response for "go to the kitchen and bring me the red cup":
        [
          {{"action_type": "navigate", "parameters": {{"location": "kitchen"}}}},
          {{"action_type": "identify_object", "parameters": {{"color": "red", "type": "cup"}}}},
          {{"action_type": "manipulate", "parameters": {{"action": "pick_up", "object": "red cup"}}}},
          {{"action_type": "navigate", "parameters": {{"location": "home"}}}},
          {{"action_type": "manipulate", "parameters": {{"action": "place_down", "object": "red cup"}}}}
        ]
        
        Your response:
        """
        
        try:
            client = openai.OpenAI(api_key=self.llm_api_key)
            
            response = client.chat.completions.create(
                model=self.llm_model,
                messages=[
                    {"role": "system", "content": "You are a cognitive planner for a humanoid robot. Generate JSON action sequences for robot commands."},
                    {"role": "user", "content": prompt}
                ],
                temperature=0.3,
                max_tokens=500
            )
            
            # Extract action sequence from response
            content = response.choices[0].message.content.strip()
            
            # Extract JSON from the response (in case the LLM adds explanation)
            import re
            json_match = re.search(r'\[.*\]', content, re.DOTALL)
            if json_match:
                json_str = json_match.group(0)
                action_sequence = json.loads(json_str)
                return action_sequence
            else:
                self.get_logger().error(f"Could not extract JSON from LLM response: {content}")
                return None
                
        except Exception as e:
            self.get_logger().error(f"Error generating action sequence: {e}")
            return None

    def execute_action_sequence(self, action_sequence):
        """Execute the planned action sequence"""
        for action in action_sequence:
            action_type = action.get('action_type', '')
            parameters = action.get('parameters', {})
            
            if action_type == 'navigate':
                self.execute_navigation(parameters)
            elif action_type == 'manipulate':
                self.execute_manipulation(parameters)
            elif action_type == 'identify_object':
                self.execute_object_identification(parameters)
            # Add other action types as needed
            else:
                self.get_logger().warn(f"Unknown action type: {action_type}")

    def execute_navigation(self, params):
        """Execute navigation action"""
        location = params.get('location', '')
        if location:
            self.get_logger().info(f"Navigating to {location}")
            # In a real implementation, this would call navigation action server
            # For now, we'll just log it
        else:
            self.get_logger().warn("Navigation action missing location parameter")

    def execute_manipulation(self, params):
        """Execute manipulation action"""
        action = params.get('action', '')
        obj = params.get('object', 'object')
        self.get_logger().info(f"Performing {action} on {obj}")
        # In a real implementation, this would call manipulation action server

    def execute_object_identification(self, params):
        """Execute object identification action"""
        color = params.get('color', '')
        obj_type = params.get('type', 'object')
        self.get_logger().info(f"Identifying {color} {obj_type}")
        # In a real implementation, this would call object detection


def main(args=None):
    rclpy.init(args=args)
    planner = CognitivePlanner()
    
    try:
        rclpy.spin(planner)
    except KeyboardInterrupt:
        planner.get_logger().info("Cognitive planner interrupted by user")
    finally:
        planner.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
```

## Multimodal Integration

### Vision-Language-Action Pipeline

Combining all components into a unified VLA pipeline:

```python
# ros-workspaces/module_4_vla_ws/src/vla_examples/vla_pipeline.py
import rclpy
from rclpy.node import Node
from std_msgs.msg import String, Bool
from sensor_msgs.msg import Image, CameraInfo
from geometry_msgs.msg import Pose
import cv2
from cv_bridge import CvBridge
import numpy as np
import torch
import openai


class VLAPipeline(Node):
    def __init__(self):
        super().__init__('vla_pipeline')
        
        # Publishers
        self.response_publisher = self.create_publisher(
            String, 'robot_response', 10)
        self.status_publisher = self.create_publisher(
            String, 'vla_status', 10)
        
        # Subscribers
        self.command_subscriber = self.create_subscription(
            String, 'validated_command', self.command_callback, 10)
        self.image_subscriber = self.create_subscription(
            Image, 'camera/rgb/image_raw', self.image_callback, 10)
        self.camera_info_subscriber = self.create_subscription(
            CameraInfo, 'camera/rgb/camera_info', self.camera_info_callback, 10)
        
        # Internal state
        self.cv_bridge = CvBridge()
        self.latest_image = None
        self.camera_info = None
        self.llm_api_key = os.getenv('OPENAI_API_KEY')
        
        # Initialize status
        status_msg = String()
        status_msg.data = "VLA system initialized and ready"
        self.status_publisher.publish(status_msg)
        
        self.get_logger().info("VLA pipeline initialized")

    def command_callback(self, msg):
        """Process voice command with visual context"""
        command = msg.data
        
        if self.latest_image is not None:
            # Process command with visual context
            response = self.process_command_with_vision(command, self.latest_image)
        else:
            # Process command without visual context
            response = self.process_command_without_vision(command)
        
        if response:
            response_msg = String()
            response_msg.data = response
            self.response_publisher.publish(response_msg)
            self.get_logger().info(f"Response: {response}")

    def image_callback(self, msg):
        """Store latest image for visual processing"""
        try:
            self.latest_image = self.cv_bridge.imgmsg_to_cv2(msg, desired_encoding='bgr8')
        except Exception as e:
            self.get_logger().error(f"Error converting image: {e}")

    def camera_info_callback(self, msg):
        """Store camera information"""
        self.camera_info = msg

    def process_command_with_vision(self, command, image):
        """Process command using both vision and language models"""
        if not self.llm_api_key:
            return "VLA system not configured with API key"
        
        try:
            # For multimodal processing, we'll use GPT-4 Vision or similar
            # For now, we'll use the image with text command
            # This is a simplified example - real implementation would be more complex
            
            # Convert image to base64 for API (simplified)
            _, buffer = cv2.imencode('.jpg', image, [cv2.IMWRITE_JPEG_QUALITY, 70])
            # In a real implementation, we'd send the image to the LLM
            
            prompt = f"""
            The user said: "{command}"
            
            The robot sees the following environment:
            [Visual context would be provided here in a complete implementation]
            
            How should the robot respond to this command based on what it sees?
            Respond with a concise text response and action plan for the robot.
            """
            
            client = openai.OpenAI(api_key=self.llm_api_key)
            
            response = client.chat.completions.create(
                model="gpt-3.5-turbo",  # Would use gpt-4-vision-preview if available
                messages=[
                    {"role": "system", "content": "You are a helpful assistant for a humanoid robot. The robot needs to understand user commands in the context of its visual environment."},
                    {"role": "user", "content": prompt}
                ],
                temperature=0.3,
                max_tokens=200
            )
            
            return response.choices[0].message.content.strip()
        
        except Exception as e:
            self.get_logger().error(f"Error in multimodal processing: {e}")
            return "Sorry, I couldn't process that command with my current visual input."

    def process_command_without_vision(self, command):
        """Process command without visual context"""
        if not self.llm_api_key:
            return "VLA system not configured with API key"
        
        try:
            prompt = f"""
            A humanoid robot received this command: "{command}"
            
            How should the robot respond? Provide a helpful and appropriate response.
            """
            
            client = openai.OpenAI(api_key=self.llm_api_key)
            
            response = client.chat.completions.create(
                model="gpt-3.5-turbo",
                messages=[
                    {"role": "system", "content": "You are a helpful assistant for a humanoid robot. Provide appropriate responses to user commands."},
                    {"role": "user", "content": prompt}
                ],
                temperature=0.3,
                max_tokens=150
            )
            
            return response.choices[0].message.content.strip()
        
        except Exception as e:
            self.get_logger().error(f"Error in language processing: {e}")
            return "Sorry, I couldn't understand that command."

def main(args=None):
    rclpy.init(args=args)
    vla_pipeline = VLAPipeline()
    
    try:
        rclpy.spin(vla_pipeline)
    except KeyboardInterrupt:
        vla_pipeline.get_logger().info("VLA pipeline interrupted by user")
    finally:
        vla_pipeline.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
```

## Conversation Management

### Conversation Manager Node

Finally, let's create a conversation management system:

```python
# ros-workspaces/module_4_vla_ws/src/vla_examples/conversation_manager.py
import rclpy
from rclpy.node import Node
from std_msgs.msg import String
from std_srvs.srv import Empty
import time
from collections import deque


class ConversationManager(Node):
    def __init__(self):
        super().__init__('conversation_manager')
        
        # Publishers
        self.speech_publisher = self.create_publisher(
            String, 'robot_speech', 10)
        self.conversation_log_publisher = self.create_publisher(
            String, 'conversation_log', 10)
        
        # Subscribers
        self.command_subscriber = self.create_subscription(
            String, 'validated_command', self.command_callback, 10)
        self.response_subscriber = self.create_subscription(
            String, 'robot_response', self.response_callback, 10)
        
        # Services
        self.clear_history_service = self.create_service(
            Empty, 'clear_conversation_history', self.clear_history_callback)
        
        # Conversation state
        self.conversation_history = deque(maxlen=20)  # Keep last 20 exchanges
        self.last_speech_time = time.time()
        self.speech_cooldown = 1.0  # Minimum time between speech outputs
        
        # Add initial greeting
        greeting = "Hello! I am your robotic assistant. How can I help you today?"
        self.add_to_history("System", greeting)
        self.publish_speech(greeting)
        
        self.get_logger().info("Conversation manager initialized")

    def command_callback(self, msg):
        """Process user command"""
        command = msg.data
        self.add_to_history("User", command)
        
        # Don't immediately publish - wait for response
        self.get_logger().info(f"User said: {command}")

    def response_callback(self, msg):
        """Process robot response"""
        response = msg.data
        self.add_to_history("Robot", response)
        
        # Publish speech if not in cooldown
        current_time = time.time()
        if current_time - self.last_speech_time >= self.speech_cooldown:
            self.publish_speech(response)
            self.last_speech_time = current_time
        else:
            # If still in cooldown, publish after cooldown
            time.sleep(self.speech_cooldown - (current_time - self.last_speech_time))
            self.publish_speech(response)
            self.last_speech_time = time.time()

    def add_to_history(self, speaker, text):
        """Add conversation turn to history"""
        timestamp = time.strftime("%H:%M:%S")
        entry = f"[{timestamp}] {speaker}: {text}"
        self.conversation_history.append(entry)
        
        # Log to console
        self.get_logger().info(entry)
        
        # Publish to conversation log topic
        log_msg = String()
        log_msg.data = entry
        self.conversation_log_publisher.publish(log_msg)

    def publish_speech(self, text):
        """Publish robot speech"""
        speech_msg = String()
        speech_msg.data = text
        self.speech_publisher.publish(speech_msg)
        
        self.get_logger().info(f"Robot speaking: {text}")

    def clear_history_callback(self, request, response):
        """Clear conversation history"""
        self.conversation_history.clear()
        self.get_logger().info("Conversation history cleared")
        return response

def main(args=None):
    rclpy.init(args=args)
    conversation_manager = ConversationManager()
    
    try:
        rclpy.spin(conversation_manager)
    except KeyboardInterrupt:
        conversation_manager.get_logger().info("Conversation manager interrupted by user")
    finally:
        conversation_manager.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
```

## Practice Exercises

### Exercise 1: Voice Command Pipeline
1. Implement a complete voice command pipeline using the provided code
2. Test with various voice commands
3. Validate command safety before execution
4. Document the process and any challenges encountered

### Exercise 2: LLM Cognitive Planning
1. Enhance the cognitive planner with more sophisticated action planning
2. Add context awareness based on robot's current state
3. Implement plan validation before execution
4. Test with complex multi-step commands

### Exercise 3: Multimodal Integration
1. Combine vision and language processing in your robot
2. Create a system that responds differently based on visual context
3. Test with commands that require visual understanding
4. Evaluate the effectiveness of visual context in improving responses

## Assignment: Complete VLA System

Create a complete VLA system that:
1. Accepts voice commands from a microphone
2. Processes them through the validation pipeline
3. Generates action sequences using LLM cognitive planning
4. Incorporates visual context when available
5. Manages conversations with appropriate responses
6. Includes a launch file to start the complete system
7. Documentation of all components and their integration

## Summary

In these weeks, you've learned to:

- Process voice commands using Whisper and speech recognition
- Implement LLM-based cognitive planning for action generation
- Create multimodal systems combining vision, language, and action
- Build conversation management systems for natural interaction
- Validate and ensure safe execution of VLA outputs

This completes the VLA system that brings together all the modules into a conversational, intelligent robot.

## Additional Resources

- [OpenAI Whisper Documentation](https://platform.openai.com/docs/guides/speech-to-text)
- [ROS 2 with LLM Integration Examples](https://github.com/ros2/llm_integration_examples)
- [Vision-Language-Action Research Papers](https://arxiv.org/search/?query=vision+language+action&searchtype=all&abstracts=show&order=-announced_date_first&size=25)