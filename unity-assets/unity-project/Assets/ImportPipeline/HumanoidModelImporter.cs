using UnityEngine;
using UnityEditor;
using System.IO;

public class HumanoidModelImporter : AssetPostprocessor
{
    // This script runs automatically when assets are imported
    void OnPreprocessModel()
    {
        // Only apply to humanoid models
        if (assetPath.ToLower().Contains("humanoid") || 
            assetPath.ToLower().Contains("robot") || 
            assetPath.Contains("urdf"))
        {
            ModelImporter modelImporter = assetImporter as ModelImporter;
            
            // Configure import settings for humanoid robots
            modelImporter.globalScale = 1.0f;
            modelImporter.meshCompression = ModelImporterMeshCompression.Off;
            modelImporter.isReadable = true;
            modelImporter.optimizeMeshPolygons = true;
            modelImporter.optimizeMeshVertices = true;
            
            // Set up humanoid avatar
            modelImporter.animationType = ModelImporterAnimationType.Human;
            modelImporter.humanDescription = CreateHumanoidDescription();
        }
    }
    
    private HumanDescription CreateHumanoidDescription()
    {
        HumanDescription description = new HumanDescription();
        
        // Define humanoid bone mappings
        // This is a simplified example - real implementation would need to map based on actual model
        description.human = new HumanBone[]
        {
            // Example mappings - adjust based on your model's bone names
            new HumanBone { boneName = "Hips", humanName = "Hips" },
            new HumanBone { boneName = "Spine", humanName = "Spine" },
            new HumanBone { boneName = "Chest", humanName = "Chest" },
            new HumanBone { boneName = "Neck", humanName = "Neck" },
            new HumanBone { boneName = "Head", humanName = "Head" },
            
            // Left arm
            new HumanBone { boneName = "LeftShoulder", humanName = "LeftShoulder" },
            new HumanBone { boneName = "LeftArm", humanName = "LeftUpperArm" },
            new HumanBone { boneName = "LeftForeArm", humanName = "LeftLowerArm" },
            new HumanBone { boneName = "LeftHand", humanName = "LeftHand" },
            
            // Right arm
            new HumanBone { boneName = "RightShoulder", humanName = "RightShoulder" },
            new HumanBone { boneName = "RightArm", humanName = "RightUpperArm" },
            new HumanBone { boneName = "RightForeArm", humanName = "RightLowerArm" },
            new HumanBone { boneName = "RightHand", humanName = "RightHand" },
            
            // Left leg
            new HumanBone { boneName = "LeftUpLeg", humanName = "LeftUpperLeg" },
            new HumanBone { boneName = "LeftLeg", humanName = "LeftLowerLeg" },
            new HumanBone { boneName = "LeftFoot", humanName = "LeftFoot" },
            new HumanBone { boneName = "LeftToeBase", humanName = "LeftToes" },
            
            // Right leg
            new HumanBone { boneName = "RightUpLeg", humanName = "RightUpperLeg" },
            new HumanBone { boneName = "RightLeg", humanName = "RightLowerLeg" },
            new HumanBone { boneName = "RightFoot", humanName = "RightFoot" },
            new HumanBone { boneName = "RightToeBase", humanName = "RightToes" }
        };
        
        // Define human transforms
        description.skeleton = new Transform[]
        {
            // The skeleton transforms would be populated based on the actual model
        };
        
        // Set arm and leg ratios
        description.armStretch = 0.05f;
        description.legStretch = 0.05f;
        description.upperArmTwist = 0.5f;
        description.lowerArmTwist = 0.5f;
        description.upperLegTwist = 0.5f;
        description.lowerLegTwist = 0.5f;
        description.feetSpacing = 0f;
        description.hasTranslationDoF = false;
        
        return description;
    }
    
    // Process materials after import
    void OnPostprocessMaterial(Material material)
    {
        // Set up standard shader for robot materials
        if (material.shader.name != "Standard")
        {
            material.shader = Shader.Find("Standard");
        }
        
        // Ensure proper metallic and smoothness values for robot aesthetics
        if (material.HasProperty("_Metallic"))
        {
            material.SetFloat("_Metallic", 0.5f);
        }
        
        if (material.HasProperty("_Smoothness"))
        {
            material.SetFloat("_Smoothness", 0.5f);
        }
    }
}

// Editor script to help with humanoid model setup
#if UNITY_EDITOR
public class HumanoidModelSetup : Editor
{
    [MenuItem("Tools/Physical AI/Humanoid Robot Setup")]
    static void SetupHumanoidRobot()
    {
        GameObject selectedGameObject = Selection.activeGameObject;
        
        if (selectedGameObject == null)
        {
            Debug.LogError("Please select a humanoid robot model in the hierarchy");
            return;
        }
        
        // Add necessary components for ROS integration
        if (selectedGameObject.GetComponent<ROSConnection>() == null)
        {
            selectedGameObject.AddComponent<ROSConnection>();
        }
        
        // Tag the object as Robot for easy identification
        selectedGameObject.tag = "Robot";
        
        Debug.Log("Humanoid robot model setup complete");
    }
}
#endif