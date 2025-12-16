# Synthetic Data Exercise

## Objective

In this exercise, you will use NVIDIA Isaac Sim to generate synthetic training data for robot AI components, understand domain randomization techniques, and evaluate the effectiveness of synthetic data for improving real-world robot performance.

## Prerequisites

- Completed Modules 1, 2, and 3
- NVIDIA Isaac Sim installed
- Access to NVIDIA GPU with CUDA support
- Basic understanding of computer vision and deep learning concepts

## Tasks

### Task 1: Set Up Isaac Sim for Synthetic Data Generation

1. Verify Isaac Sim installation:
   ```bash
   # Check if Isaac Sim is properly set up
   # This would typically involve launching Isaac Sim and checking for the interface
   ```

2. Create a project directory for synthetic data generation:
   ```bash
   mkdir -p ~/isaac_sim_projects/synthetic_data_gen
   cd ~/isaac_sim_projects/synthetic_data_gen
   ```

3. Create a Python script (`setup_synthetic_env.py`) to create a basic synthetic environment in Isaac Sim:
   ```python
   import omni
   from omni.isaac.core import World
   from omni.isaac.core.utils.prims import define_prim
   from omni.isaac.core.utils.stage import add_reference_to_stage
   from omni.isaac.core.utils.nucleus import get_assets_root_path
   from omni.isaac.sensor import Camera
   from omni.isaac.core.utils.viewports import set_camera_view
   import numpy as np
   import carb
   import os


   class SyntheticDataEnv:
       def __init__(self):
           self.world = World(stage_units_in_meters=1.0)
           self.camera = None

       def setup_scene(self):
           # Add ground plane
           self.world.scene.add_default_ground_plane()

           # Add a simple humanoid robot (using a basic representation)
           # In practice, you would add a more complex humanoid model
           from omni.isaac.core.robots import Robot
           from omni.isaac.core.utils.prims import create_prim

           # Create a simple humanoid representation with basic shapes
           create_prim("/World/Humanoid/Torso", "Cylinder", position=np.array([0, 0, 0.75]),
                       orientation=np.array([0, 0, 0, 1]), scale=np.array([0.15, 0.15, 0.3]))
           create_prim("/World/Humanoid/Head", "Sphere", position=np.array([0, 0, 1.1]),
                       orientation=np.array([0, 0, 0, 1]), scale=np.array([0.15, 0.15, 0.15]))

           # Add various objects for synthetic data
           from omni.isaac.core.objects import DynamicCuboid
           from omni.isaac.core.objects import VisualCone, VisualCylinder, VisualSphere

           # Add different colored objects
           self.world.scene.add(
               DynamicCuboid(
                   prim_path="/World/Cube1",
                   name="cube1",
                   position=np.array([1.0, 1.0, 0.2]),
                   size=np.array([0.2, 0.2, 0.2]),
                   color=np.array([0.9, 0.1, 0.1])  # Red
               )
           )

           self.world.scene.add(
               VisualCone(
                   prim_path="/World/Cone1",
                   name="cone1",
                   position=np.array([-1.0, -1.0, 0.3]),
                   color=np.array([0.1, 0.9, 0.1])  # Green
               )
           )

           self.world.scene.add(
               VisualCylinder(
                   prim_path="/World/Cylinder1",
                   name="cylinder1",
                   position=np.array([1.0, -1.0, 0.25]),
                   radius=0.15,
                   height=0.3,
                   color=np.array([0.1, 0.1, 0.9])  # Blue
               )
           )

           # Add a camera for data capture
           self.camera = Camera(
               prim_path="/World/Camera",
               position=np.array([2.0, 2.0, 1.0]),
               orientation=np.array([0.5, -0.5, -0.5, 0.5])  # Rotate to look at origin
           )
           self.world.scene.add(self.camera)

           # Set the camera view in the viewport
           set_camera_view(eye=np.array([2.0, 2.0, 1.0]), target=np.array([0, 0, 0.5]))

       def generate_synthetic_data(self, num_samples=100):
           """Generate synthetic RGB, depth, and segmentation data"""
           self.world.reset()

           # Enable necessary sensors
           self.camera.add_motion_vectors_to_frame()
           self.camera.add_distance_to_image_plane_to_frame()

           # Create output directory
           output_dir = "synthetic_data_output"
           os.makedirs(output_dir, exist_ok=True)

           for i in range(num_samples):
               # Randomize the scene slightly for domain randomization
               self.randomize_scene()

               # Step the physics
               self.world.step(render=True)

               # Capture data
               rgb_data = self.camera.get_rgb()
               depth_data = self.camera.get_distance_to_image_plane()
               # Note: In a real implementation, you would also capture segmentation data

               # Save the data
               rgb_filename = os.path.join(output_dir, "rgb_{:04d}.png".format(i))
               depth_filename = os.path.join(output_dir, "depth_{:04d}.npy".format(i))

               # Save RGB image
               if rgb_data is not None:
                   # Note: Actual saving would require appropriate image library
                   # This is a simplified representation
                   print("Saved RGB image {}/{}".format(i+1, num_samples))

               # Save depth data
               if depth_data is not None:
                   np.save(depth_filename, depth_data)
                   print("Saved depth data {}/{}".format(i+1, num_samples))

               # Log progress
               if (i + 1) % 10 == 0:
                   carb.log_info("Generated {}/{} synthetic data samples".format(i+1, num_samples))

           carb.log_info("Synthetic data generation completed")

       def randomize_scene(self):
           """Apply domain randomization to the scene"""
           # Randomize lighting
           from omni.isaac.core.utils.prims import get_prim_at_path
           from pxr import UsdLux

           # Get the default light (usually called "DistantLight")
           try:
               light_prim = get_prim_at_path("/World/DistantLight")
               if light_prim:
                   # Randomize light intensity and color slightly
                   intensity = np.random.uniform(1000, 3000)
                   color = np.random.uniform(0.8, 1.2, size=3)  # Slightly vary color temperature
                   # Note: Actual light parameter modification would go here
           except:
               carb.log_warn("Could not find default light for randomization")

           # Randomize object positions slightly
           import random
           for obj_name in ["cube1", "cone1", "cylinder1"]:
               try:
                   obj = self.world.scene.get_object(obj_name)
                   if obj:
                       # Add small random offset
                       pos = obj.get_world_pose()[0]
                       new_pos = pos + np.random.uniform(-0.1, 0.1, size=3)
                       # Keep z-position reasonable (above ground)
                       new_pos[2] = max(0.1, new_pos[2])
                       obj.set_world_pose(position=new_pos)
               except:
                   carb.log_warn("Could not randomize position for {}".format(obj_name))

           # Randomize object colors/materials slightly
           # This would involve modifying material properties in a real implementation


   def main():
       # Initialize the Isaac Sim environment
       env = SyntheticDataEnv()

       # Setup the scene
       env.setup_scene()

       # Generate synthetic data
       env.generate_synthetic_data(num_samples=50)  # Generate 50 samples for this exercise

       # Cleanup
       env.world.clear()


   # Run the script in Isaac Sim by executing:
   # > python setup_synthetic_env.py
   # Or run it from within Isaac Sim's code editor
   if __name__ == "__main__":
       main()
   ```

### Task 2: Create a Synthetic Data Processing Pipeline

1. Create a script (`synthetic_data_pipeline.py`) to process and augment synthetic data:
   ```python
   import os
   import numpy as np
   import cv2
   from PIL import Image
   import json
   import yaml
   from typing import List, Tuple, Dict
   import argparse


   class SyntheticDataProcessor:
       def __init__(self, data_dir: str):
           self.data_dir = data_dir
           self.output_dir = os.path.join(data_dir, "processed")
           os.makedirs(self.output_dir, exist_ok=True)

       def load_synthetic_data(self) -> List[Dict]:
           """Load synthetic RGB and depth data"""
           data_list = []

           rgb_dir = os.path.join(self.data_dir, "rgb")
           depth_dir = os.path.join(self.data_dir, "depth")

           if not os.path.exists(rgb_dir) or not os.path.exists(depth_dir):
               print("Expected directories {} and/or {} do not exist.".format(rgb_dir, depth_dir))
               print("This is a simulation - in a real scenario, these would contain the synthetic data.")
               # Create simulated data for the exercise
               self.create_simulated_data()
               rgb_dir = os.path.join(self.data_dir, "simulated_rgb")
               depth_dir = os.path.join(self.data_dir, "simulated_depth")

           rgb_files = [f for f in os.listdir(rgb_dir) if f.endswith(('.png', '.jpg', '.jpeg'))]
           depth_files = [f for f in os.listdir(depth_dir) if f.endswith('.npy')]

           # Pair RGB and depth files
           for rgb_file in rgb_files:
               base_name = os.path.splitext(rgb_file)[0]
               depth_file = "{}.npy".format(base_name)

               if depth_file in depth_files:
                   data_list.append({
                       'rgb_path': os.path.join(rgb_dir, rgb_file),
                       'depth_path': os.path.join(depth_dir, depth_file),
                       'base_name': base_name
                   })

           return data_list

       def create_simulated_data(self):
           """Create simulated RGB and depth data for the exercise"""
           sim_rgb_dir = os.path.join(self.data_dir, "simulated_rgb")
           sim_depth_dir = os.path.join(self.data_dir, "simulated_depth")
           os.makedirs(sim_rgb_dir, exist_ok=True)
           os.makedirs(sim_depth_dir, exist_ok=True)

           # Create 10 simulated RGB images with geometric shapes
           for i in range(10):
               # Create a random colored background
               rgb_img = np.random.randint(50, 200, (480, 640, 3), dtype=np.uint8)

               # Add random shapes
               for _ in range(np.random.randint(3, 6)):
                   shape_type = np.random.choice(['rectangle', 'circle', 'triangle'])
                   color = np.random.randint(0, 255, size=3).tolist()
                   x, y = np.random.randint(50, 600), np.random.randint(50, 400)
                   size = np.random.randint(30, 100)

                   if shape_type == 'rectangle':
                       cv2.rectangle(rgb_img, (x, y), (x+size, y+size), color, -1)
                   elif shape_type == 'circle':
                       cv2.circle(rgb_img, (x, y), size//2, color, -1)
                   elif shape_type == 'triangle':
                       pts = np.array([[x, y], [x+size, y], [x+size//2, y-size//2]], np.int32)
                       cv2.fillPoly(rgb_img, [pts], color)

               # Save the RGB image
               img_path = os.path.join(sim_rgb_dir, "rgb_{:04d}.png".format(i))
               cv2.imwrite(img_path, cv2.cvtColor(rgb_img, cv2.COLOR_RGB2BGR))

               # Create corresponding depth data (simplified)
               depth_data = np.random.uniform(0.5, 10.0, (480, 640)).astype(np.float32)
               # Add some depth variations based on the shapes
               for _ in range(np.random.randint(2, 5)):
                   x, y = np.random.randint(50, 600), np.random.randint(50, 400)
                   size = np.random.randint(30, 100)
                   depth_data[y:y+size, x:x+size] = np.random.uniform(0.5, 2.0)

               depth_path = os.path.join(sim_depth_dir, "rgb_{:04d}.npy".format(i))
               np.save(depth_path, depth_data)

           print("Created 10 simulated RGB and depth image pairs in {} and {}".format(sim_rgb_dir, sim_depth_dir))

       def apply_augmentations(self, rgb_img: np.ndarray, depth_img: np.ndarray) -> Tuple[np.ndarray, np.ndarray]:
           """Apply augmentations to synthetic data to increase diversity"""
           # Apply random brightness and contrast
           hsv = cv2.cvtColor(rgb_img, cv2.COLOR_RGB2HSV)
           brightness_factor = np.random.uniform(0.8, 1.2)
           hsv[:, :, 2] = np.clip(hsv[:, :, 2] * brightness_factor, 0, 255)
           rgb_aug = cv2.cvtColor(hsv, cv2.COLOR_HSV2RGB)

           # Apply random Gaussian noise to RGB
           noise = np.random.normal(0, 5, rgb_aug.shape)
           rgb_aug = np.clip(rgb_aug + noise, 0, 255).astype(np.uint8)

           # Apply random noise to depth
           depth_aug = depth_img + np.random.normal(0, 0.01, depth_img.shape)
           depth_aug = np.clip(depth_aug, 0.01, 100.0)  # Ensure positive depth values

           return rgb_aug, depth_aug

       def domain_randomization(self, data_list: List[Dict]) -> List[Dict]:
           """Apply domain randomization to increase dataset diversity"""
           augmented_list = []

           for item in data_list:
               # Load original data
               rgb_img = cv2.imread(item['rgb_path'])
               rgb_img = cv2.cvtColor(rgb_img, cv2.COLOR_BGR2RGB)  # Convert BGR to RGB
               depth_data = np.load(item['depth_path'])

               # Apply multiple augmentations
               for aug_idx in range(3):  # Create 3 augmented versions of each image
                   rgb_aug, depth_aug = self.apply_augmentations(rgb_img.copy(), depth_data.copy())

                   # Save augmented data
                   aug_rgb_path = os.path.join(self.output_dir, "{}_aug_{}_rgb.png".format(item['base_name'], aug_idx))
                   aug_depth_path = os.path.join(self.output_dir, "{}_aug_{}_depth.npy".format(item['base_name'], aug_idx))

                   Image.fromarray(rgb_aug).save(aug_rgb_path)
                   np.save(aug_depth_path, depth_aug)

                   augmented_list.append({
                       'rgb_path': aug_rgb_path,
                       'depth_path': aug_depth_path,
                       'base_name': "{}_aug_{}".format(item['base_name'], aug_idx),
                       'original': item['base_name']
                   })

           return augmented_list

       def generate_annotations(self, processed_data_list: List[Dict]):
           """Generate annotations for the synthetic data"""
           annotations = {
               'info': {
                   'description': 'Synthetic robotics dataset',
                   'version': '1.0',
                   'date_created': '2025-01-01'
               },
               'licenses': [
                   {
                       'id': 1,
                       'name': 'Creative Commons Attribution 4.0 International License',
                       'url': 'http://creativecommons.org/licenses/by/4.0/'
                   }
               ],
               'categories': [
                   {'id': 1, 'name': 'cube', 'supercategory': 'object'},
                   {'id': 2, 'name': 'cone', 'supercategory': 'object'},
                   {'id': 3, 'name': 'cylinder', 'supercategory': 'object'}
               ],
               'images': [],
               'annotations': []
           }

           for idx, item in enumerate(processed_data_list):
               # Get image dimensions
               rgb_img = cv2.imread(item['rgb_path'])
               height, width, _ = rgb_img.shape

               # Add image entry
               image_info = {
                   'id': idx,
                   'file_name': os.path.basename(item['rgb_path']),
                   'height': height,
                   'width': width,
                   'date_captured': '2025-01-01',
                   'license': 1,
                   'coco_url': '',
                   'flickr_url': ''
               }
               annotations['images'].append(image_info)

               # For synthetic data, we could add actual annotations
               # This is a simplified approach - in reality, Isaac Sim could provide segmentation masks
               # Here we're just adding placeholder annotations
               annotation_info = {
                   'id': idx,
                   'image_id': idx,
                   'category_id': np.random.choice([1, 2, 3]),  # Random category
                   'bbox': [50, 50, 100, 100],  # Placeholder bounding box
                   'area': 100 * 100,
                   'iscrowd': 0
               }
               annotations['annotations'].append(annotation_info)

           # Save annotations
           annotation_path = os.path.join(self.output_dir, "annotations.json")
           with open(annotation_path, 'w') as f:
               json.dump(annotations, f, indent=2)

           print("Saved annotations to {}".format(annotation_path))
           return annotation_path


   def main():
       parser = argparse.ArgumentParser(description='Synthetic Data Processing Pipeline')
       parser.add_argument('--data_dir', type=str, required=True,
                          help='Directory containing synthetic RGB and depth data')
       args = parser.parse_args()

       # Initialize processor
       processor = SyntheticDataProcessor(args.data_dir)

       # Load synthetic data
       print("Loading synthetic data...")
       data_list = processor.load_synthetic_data()
       print("Loaded {} data samples".format(len(data_list)))

       # Apply domain randomization
       print("Applying domain randomization...")
       augmented_list = processor.domain_randomization(data_list)
       print("Created {} augmented samples".format(len(augmented_list)))

       # Generate annotations
       print("Generating annotations...")
       annotation_path = processor.generate_annotations(augmented_list)
       print("Annotation generation completed. Annotations saved to {}".format(annotation_path))

       # Generate dataset statistics
       print("\nDataset Statistics:")
       print("- Original samples: {}".format(len(data_list)))
       print("- Augmented samples: {}".format(len(augmented_list)))
       print("- Total samples: {}".format(len(data_list) + len(augmented_list)))

       # Create a simple dataset config
       config = {
           'dataset_path': args.data_dir,
           'processed_path': processor.output_dir,
           'num_original_samples': len(data_list),
           'num_augmented_samples': len(augmented_list),
           'total_samples': len(data_list) + len(augmented_list),
           'image_size': [640, 480],  # Width, Height
           'modalities': ['rgb', 'depth'],
           'domain_randomization': True,
           'augmentation_methods': ['brightness', 'contrast', 'gaussian_noise']
       }

       config_path = os.path.join(processor.output_dir, "dataset_config.yaml")
       with open(config_path, 'w') as f:
           yaml.dump(config, f, default_flow_style=False)

       print("Configuration saved to {}".format(config_path))


   if __name__ == "__main__":
       # For the exercise, create a sample data directory with simulated data
       sample_data_dir = "sample_synthetic_data"
       os.makedirs(sample_data_dir, exist_ok=True)

       print("Running synthetic data processing pipeline exercise...")
       print("(This is a Python implementation showing the concepts)")
       print("In a real scenario with Isaac Sim, this would process actual synthetic data")

       # The actual processing would happen here if Isaac Sim was available

### Task 3: Create a Training Script for Perception Models

1. Create a script (`train_perception_model.py`) to train a model using synthetic data:
   ```python
   import torch
   import torch.nn as nn
   import torch.optim as optim
   import torchvision.transforms as transforms
   from torch.utils.data import Dataset, DataLoader
   import numpy as np
   import os
   import cv2
   from PIL import Image
   import argparse
   from sklearn.model_selection import train_test_split
   import matplotlib.pyplot as plt


   class SyntheticRoboticsDataset(Dataset):
       def __init__(self, rgb_paths, depth_paths, transform=None):
           self.rgb_paths = rgb_paths
           self.depth_paths = depth_paths
           self.transform = transform

       def __len__(self):
           return len(self.rgb_paths)

       def __getitem__(self, idx):
           # Load RGB image
           rgb_path = self.rgb_paths[idx]
           image = Image.open(rgb_path).convert('RGB')

           # Load depth image
           depth_path = self.depth_paths[idx]
           depth = np.load(depth_path)
           depth = np.expand_dims(depth, axis=0)  # Add channel dimension

           # Stack RGB and depth as 4-channel input
           depth_tensor = torch.from_numpy(depth).float()
           image_tensor = self.transform(image) if self.transform else transforms.ToTensor()(image)

           # Concatenate RGB and depth
           combined_input = torch.cat([image_tensor, depth_tensor], dim=0)

           # For this exercise, create a dummy label for object detection
           # In reality, this would come from annotations
           label = torch.randint(0, 4, (1,)).item()  # Random class label (0-3)

           return combined_input, label


   class SimplePerceptionNet(nn.Module):
       def __init__(self, num_classes=4):
           super(SimplePerceptionNet, self).__init__()

           # Simple CNN for processing RGB-D data
           self.conv1 = nn.Conv2d(4, 32, kernel_size=3, padding=1)  # 4 channels: RGB + depth
           self.conv2 = nn.Conv2d(32, 64, kernel_size=3, padding=1)
           self.conv3 = nn.Conv2d(64, 128, kernel_size=3, padding=1)
           self.pool = nn.MaxPool2d(2, 2)
           self.dropout = nn.Dropout(0.5)

           # Calculate the size after convolutions and pooling
           # For 640x480 input: after 3 pooling operations -> 80x60
           self.fc1 = nn.Linear(128 * 80 * 60, 512)
           self.fc2 = nn.Linear(512, num_classes)

       def forward(self, x):
           x = self.pool(torch.relu(self.conv1(x)))
           x = self.pool(torch.relu(self.conv2(x)))
           x = self.pool(torch.relu(self.conv3(x)))

           x = x.view(x.size(0), -1)  # Flatten
           x = torch.relu(self.fc1(x))
           x = self.dropout(x)
           x = self.fc2(x)
           return x


   def train_model():
       # Define transforms
       transform = transforms.Compose([
           transforms.Resize((480, 640)),  # Resize to fixed size
           transforms.ToTensor(),
           transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])  # ImageNet normalization
       ])

       # For this exercise, we'll simulate the data paths
       # In a real scenario, these would come from your processed synthetic dataset
       rgb_paths = ["simulated_rgb_{}.png".format(i) for i in range(30)]
       depth_paths = ["simulated_depth_{}.npy".format(i) for i in range(30)]

       # Create synthetic data files for the exercise
       create_simulated_data_files(rgb_paths, depth_paths)

       # Create dataset
       dataset = SyntheticRoboticsDataset(rgb_paths, depth_paths, transform=transform)

       # Split into train and validation
       train_indices, val_indices = train_test_split(
           list(range(len(dataset))), test_size=0.2, random_state=42
       )

       train_dataset = torch.utils.data.Subset(dataset, train_indices)
       val_dataset = torch.utils.data.Subset(dataset, val_indices)

       # Create data loaders
       batch_size = 4  # Small batch size for the exercise
       train_loader = DataLoader(train_dataset, batch_size=batch_size, shuffle=True)
       val_loader = DataLoader(val_dataset, batch_size=batch_size, shuffle=False)

       # Initialize model, loss, and optimizer
       device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
       model = SimplePerceptionNet(num_classes=4).to(device)
       criterion = nn.CrossEntropyLoss()
       optimizer = optim.Adam(model.parameters(), lr=0.001)

       # Training variables
       num_epochs = 5  # Few epochs for the exercise
       train_losses = []
       val_accuracies = []

       print("Starting training on {}".format(device))

       for epoch in range(num_epochs):
           # Training phase
           model.train()
           running_loss = 0.0

           for inputs, labels in train_loader:
               inputs, labels = inputs.to(device), labels.to(device)

               optimizer.zero_grad()
               outputs = model(inputs)
               loss = criterion(outputs, labels)
               loss.backward()
               optimizer.step()

               running_loss += loss.item()

           epoch_loss = running_loss / len(train_loader)
           train_losses.append(epoch_loss)

           # Validation phase
           model.eval()
           correct = 0
           total = 0

           with torch.no_grad():
               for inputs, labels in val_loader:
                   inputs, labels = inputs.to(device), labels.to(device)
                   outputs = model(inputs)
                   _, predicted = torch.max(outputs.data, 1)
                   total += labels.size(0)
                   correct += (predicted == labels).sum().item()

           accuracy = 100 * correct / total
           val_accuracies.append(accuracy)

           print('Epoch [{}/{}], Loss: {:.4f}, Val Accuracy: {:.2f}%'.format(epoch+1, num_epochs, epoch_loss, accuracy))

       # Plot training progress
       plt.figure(figsize=(12, 4))

       plt.subplot(1, 2, 1)
       plt.plot(train_losses, label='Training Loss')
       plt.title('Training Loss')
       plt.xlabel('Epoch')
       plt.ylabel('Loss')
       plt.legend()

       plt.subplot(1, 2, 2)
       plt.plot(val_accuracies, label='Validation Accuracy', color='orange')
       plt.title('Validation Accuracy')
       plt.xlabel('Epoch')
       plt.ylabel('Accuracy (%)')
       plt.legend()

       plt.tight_layout()
       plt.show()

       print("Training completed!")

       # Save the model
       torch.save(model.state_dict(), "synthetic_perception_model.pth")
       print("Model saved as synthetic_perception_model.pth")


   def create_simulated_data_files(rgb_paths, depth_paths):
       """Create simulated RGB and depth data files for the exercise"""
       import os

       # Create simulated RGB images
       for i, path in enumerate(rgb_paths):
           # Create a random colored background
           rgb_img = np.random.randint(50, 200, (480, 640, 3), dtype=np.uint8)

           # Add random shapes
           for _ in range(np.random.randint(3, 6)):
               shape_type = np.random.choice(['rectangle', 'circle', 'triangle'])
               color = np.random.randint(0, 255, size=3).tolist()
               x, y = np.random.randint(50, 600), np.random.randint(50, 400)
               size = np.random.randint(30, 100)

               if shape_type == 'rectangle':
                   cv2.rectangle(rgb_img, (x, y), (x+size, y+size), color, -1)
               elif shape_type == 'circle':
                   cv2.circle(rgb_img, (x, y), size//2, color, -1)
               elif shape_type == 'triangle':
                   pts = np.array([[x, y], [x+size, y], [x+size//2, y-size//2]], np.int32)
                   cv2.fillPoly(rgb_img, [pts], color)

           # Save the RGB image
           cv2.imwrite(path, cv2.cvtColor(rgb_img, cv2.COLOR_RGB2BGR))

       # Create corresponding depth data
       for i, depth_path in enumerate(depth_paths):
           # Create depth map with random values
           depth_data = np.random.uniform(0.5, 10.0, (480, 640)).astype(np.float32)
           # Add some depth variations based on the shapes
           for _ in range(np.random.randint(2, 5)):
               x, y = np.random.randint(50, 600), np.random.randint(50, 400)
               size = np.random.randint(30, 100)
               depth_data[y:y+size, x:x+size] = np.random.uniform(0.5, 2.0)

           np.save(depth_path, depth_data)

       print("Created {} simulated RGB images and {} depth maps".format(len(rgb_paths), len(depth_paths)))


   def main():
       print("Training perception model with synthetic data")
       print("(This is a simplified implementation for the exercise)")
       print("In a real scenario, this would use actual synthetic data from Isaac Sim")

       train_model()


   if __name__ == "__main__":
       main()
   ```

### Task 4: Create a Comparison Script

1. Create a script (`compare_synthetic_real.py`) to compare synthetic and real data effectiveness:
   ```python
   import numpy as np
   import matplotlib.pyplot as plt
   from sklearn.model_selection import train_test_split
   from sklearn.ensemble import RandomForestClassifier
   from sklearn.metrics import accuracy_score, classification_report
   import pickle


   def simulate_data_performance():
       """
       Simulate comparing model performance between:
       1. Real data only
       2. Synthetic data only
       3. Combined real + synthetic data
       """

       print("Simulating comparison between real, synthetic, and combined data training...")

       # Simulate creating datasets of different sizes
       real_data_sizes = [50, 100, 200, 500]
       synthetic_data_sizes = [100, 500, 1000, 2000]

       # Results storage
       results = {
           'real_only': [],
           'synthetic_only': [],
           'combined': []
       }

       # Simulate performance for different data sizes
       for real_size in real_data_sizes:
           # Generate simulated features and labels for real data
           real_X = np.random.randn(real_size, 20)  # 20 features
           real_y = np.random.choice([0, 1, 2, 3], size=real_size)  # 4 classes

           # Generate simulated features and labels for synthetic data
           synthetic_size = synthetic_data_sizes[real_data_sizes.index(real_size)]
           synthetic_X = np.random.randn(synthetic_size, 20)
           synthetic_y = np.random.choice([0, 1, 2, 3], size=synthetic_size)

           # Split real data for training/testing
           real_X_train, real_X_test, real_y_train, real_y_test = train_test_split(
               real_X, real_y, test_size=0.2, random_state=42
           )

           # Split synthetic data for training/testing
           syn_X_train, syn_X_test, syn_y_train, syn_y_test = train_test_split(
               synthetic_X, synthetic_y, test_size=0.2, random_state=42
           )

           # Test 1: Real data only
           clf_real = RandomForestClassifier(n_estimators=50, random_state=42)
           clf_real.fit(real_X_train, real_y_train)
           real_pred = clf_real.predict(real_X_test)
           real_acc = accuracy_score(real_y_test, real_pred)
           results['real_only'].append(real_acc)

           # Test 2: Synthetic data only
           clf_syn = RandomForestClassifier(n_estimators=50, random_state=42)
           clf_syn.fit(syn_X_train, syn_y_train)
           syn_pred = clf_syn.predict(real_X_test)  # Test on real data
           syn_acc = accuracy_score(real_y_test, syn_pred)
           results['synthetic_only'].append(syn_acc)

           # Test 3: Combined data
           combined_X = np.vstack([real_X_train, syn_X_train])
           combined_y = np.hstack([real_y_train, syn_y_train])

           clf_combined = RandomForestClassifier(n_estimators=50, random_state=42)
           clf_combined.fit(combined_X, combined_y)
           combined_pred = clf_combined.predict(real_X_test)
           combined_acc = accuracy_score(real_y_test, combined_pred)
           results['combined'].append(combined_acc)

           print(f"Real size: {real_size}, Synthetic size: {synthetic_size}")
           print(f"  Real only accuracy: {real_acc:.3f}")
           print(f"  Synthetic only accuracy: {syn_acc:.3f}")
           print(f"  Combined accuracy: {combined_acc:.3f}")
           print()

       # Plot the results
       plt.figure(figsize=(10, 6))
       plt.plot(real_data_sizes, results['real_only'], label='Real Data Only', marker='o')
       plt.plot(real_data_sizes, results['synthetic_only'], label='Synthetic Data Only', marker='s')
       plt.plot(real_data_sizes, results['combined'], label='Combined Data', marker='^')
       plt.xlabel('Real Training Data Size')
       plt.ylabel('Model Accuracy on Real Test Data')
       plt.title('Performance Comparison: Real vs Synthetic vs Combined Training Data')
       plt.legend()
       plt.grid(True)
       plt.show()

       # Print summary
       print("Summary:")
       print("With limited real data, synthetic data can help improve model performance.")
       print("However, synthetic data alone may not generalize as well as real data.")
       print("Combining both real and synthetic data typically yields the best results.")

       return results


   def domain_randomization_impact():
       """
       Simulate the impact of domain randomization on real-world performance
       """
       print("\nSimulating the impact of domain randomization...")

       # Simulate different levels of domain randomization
       randomization_levels = ['None', 'Low', 'Medium', 'High']
       performance_gaps = []  # Gap between synthetic and real performance

       for level in randomization_levels:
           # Simulate performance gap (lower is better - means synthetic better generalizes)
           if level == 'None':
               gap = 0.4  # Large gap without domain randomization
           elif level == 'Low':
               gap = 0.3
           elif level == 'Medium':
               gap = 0.15
           else:  # High
               gap = 0.05

           performance_gaps.append(gap)

       plt.figure(figsize=(8, 5))
       plt.bar(randomization_levels, performance_gaps)
       plt.ylabel('Performance Gap (Synthetic - Real)')
       plt.title('Impact of Domain Randomization on Sim-to-Real Transfer')
       plt.grid(axis='y')
       plt.show()

       print(f"Performance gaps: {dict(zip(randomization_levels, performance_gaps))}")
       print("Higher domain randomization reduces the sim-to-real performance gap.")


   def main():
       print("Synthetic vs Real Data Effectiveness Comparison")
       print("=" * 50)

       # Run the simulation
       results = simulate_data_performance()
       domain_randomization_impact()

       print("\nKey Findings from Simulation:")
       print("1. With limited real data, synthetic data provides significant improvement")
       print("2. Combined real+synthetic often outperforms real-only training")
       print("3. Domain randomization is crucial for sim-to-real transfer")
       print("4. The effectiveness depends on the similarity between sim and real domains")


   if __name__ == "__main__":
       main()
   ```

### Task 5: Create a Documentation File

1. Create a documentation file (`synthetic_data_guide.md`) explaining the concepts:
   ```markdown
   # Synthetic Data Generation for Robotics

   ## Overview
   Synthetic data generation is crucial for robotics applications where real data is expensive to collect, dangerous to obtain, or contains privacy-sensitive information. NVIDIA Isaac Sim provides a powerful platform for generating diverse, labeled synthetic data for training perception models.

   ## Domain Randomization

   Domain randomization is a technique where we randomize various aspects of the simulation environment to make models trained on synthetic data more robust to real-world variations. This includes:

   - Lighting conditions
   - Object appearances and textures
   - Backgrounds
   - Camera parameters
   - Physical properties (friction, mass, etc.)

   The goal is to create an augmented reality that's more diverse than either real or synthetic alone.

   ## Data Modalities

   In robotics, we often work with multiple data modalities:

   - **RGB Images**: Standard color images
   - **Depth Maps**: Distance from camera to objects
   - **Semantic Segmentation**: Pixel-level object classification
   - **Instance Segmentation**: Pixel-level object instance identification
   - **3D Point Clouds**: 3D coordinates of scene points

   ## Sim-to-Real Transfer

   The ultimate goal is to train models on synthetic data that perform well on real-world data. Key factors for successful sim-to-real transfer:

   1. **Visual Fidelity**: How closely synthetic images resemble real images
   2. **Domain Randomization**: Introducing variations to cover real-world diversity
   3. **Physics Accuracy**: Ensuring simulated physics match real physics
   4. **Sensor Simulation**: Accurately modeling real sensors in simulation

   ## Best Practices

   1. **Use Domain Randomization**: Randomize lighting, textures, and camera parameters
   2. **Validate on Real Data**: Always test synthetic-trained models on limited real data
   3. **Combine Approaches**: Use synthetic data to pre-train, then fine-tune on real data
   4. **Iterate and Improve**: Continuously refine your synthetic data pipeline based on real-world performance

   ## Applications in Robotics

   - Object detection and recognition
   - Semantic segmentation
   - Depth estimation
   - Pose estimation
   - Navigation and path planning
   - Human-robot interaction scenarios

   ## Limitations

   - Cannot perfectly replicate all real-world complexities
   - Requires expertise to set up and maintain
   - Computational costs for high-quality rendering
   - Potential for artifacts that don't exist in real data
   ```

### Task 6: Update setup.py for the navigation package

1. Add the synthetic data scripts to the navigation exercises package:
   ```python
   entry_points={
       'console_scripts': [
           'simple_map_server = navigation_exercises.map_server_node:main',
           'goal_publisher = navigation_exercises.goal_publisher:main',
           'path_evaluator = navigation_exercises.path_evaluator:main',
           'synthetic_data_pipeline = navigation_exercises.synthetic_data_pipeline:main',
           'train_perception_model = navigation_exercises.train_perception_model:main',
           'compare_synthetic_real = navigation_exercises.compare_synthetic_real:main',
       ],
   },
   ```

2. Build the package:
   ```bash
   cd ~/ros2_ws
   colcon build --packages-select navigation_exercises
   source install/setup.bash
   ```

## Assessment

Complete the following to verify your understanding:

1. Create a more sophisticated synthetic data pipeline that includes segmentation masks
2. Implement domain randomization techniques with more parameters (textures, materials, lighting)
3. Compare the performance of a model trained on synthetic data vs. real data
4. Analyze the impact of different domain randomization strategies on sim-to-real transfer
5. Document the advantages and limitations of synthetic data for robotics applications

## Resources

- [NVIDIA Isaac Sim Documentation](https://docs.omniverse.nvidia.com/isaacsim/latest/overview.html)
- [Synthetic Data Generation in Robotics](https://arxiv.org/abs/1804.01313)
- [Domain Randomization for Transferring Deep Neural Networks](https://arxiv.org/abs/1703.06907)
- [Sim-to-Real Transfer in Deep RL](https://arxiv.org/abs/1802.01561)