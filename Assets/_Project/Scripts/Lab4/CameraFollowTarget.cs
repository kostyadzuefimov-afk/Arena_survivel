using Unity.Cinemachine;
using UnityEngine;

namespace ArenaSurvival.Lab4
{
    public sealed class CameraFollowTarget : MonoBehaviour
    {
        [SerializeField] 
        private Transform cameraTarget;

        // В Cinemachine 3.x класс называется CinemachineCamera (без Virtual)
        private CinemachineCamera cinemachineCamera;

        private void Start()
        {
            // The player prefab cannot hold a reference to a scene camera.
            cinemachineCamera = FindFirstObjectByType<CinemachineCamera>();
            
            if (cameraTarget == null || cinemachineCamera == null)
            {
                Debug.LogError(
                    "Assign Camera Target and create one active Cinemachine Camera.", 
                    this);
                    
                enabled = false;
                return;
            }
            
            cinemachineCamera.Follow = cameraTarget;
            cinemachineCamera.LookAt = null;
        }

        private void OnDestroy()
        {
            if (cinemachineCamera != null && cinemachineCamera.Follow == cameraTarget)
                cinemachineCamera.Follow = null;
        }
    }
}