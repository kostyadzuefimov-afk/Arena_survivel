using UnityEngine;
using System;
using ArenaSurvival.HealthSystem;
using UnityEngine.Events;

namespace ArenaSurvival.Gameplay
{
    /// <summary>
    /// Обрабатывает смерть объекта с компонентом Health.
    ///
    /// Компонент не знает, кто нанёс урон и как именно
    /// объект должен умереть визуально. Он лишь реагирует
    /// на событие Died и выполняет заранее заданное действие.
    /// </summary>
    [RequireComponent(typeof(Health))]
    public sealed class TargetDeathHandler : MonoBehaviour
    {
        [Header("Behaviour")]
        [SerializeField]
        private bool disableOnDeath = true;

        [SerializeField, Min(0f)]
        private float destroyDelay = 0f;

        [Header("Events")]
        [SerializeField]
        private UnityEvent onDeath;

        private Health health;

        /// <summary>
        /// Публикуется при смерти. Удобно для внешних систем,
        /// которые не хотят подписываться напрямую на Health.
        /// </summary>
        public event Action<TargetDeathHandler> Died;

        private void Awake()
        {
            health =
                GetComponent<Health>();
        }

        private void OnEnable()
        {
            health.Died +=
                HandleDied;
        }

        private void OnDisable()
        {
            health.Died -=
                HandleDied;
        }

        private void HandleDied()
        {
            Died?.Invoke(this);

            onDeath?.Invoke();

            if (disableOnDeath)
            {
                gameObject.SetActive(false);
            }

            if (destroyDelay > 0f)
            {
                Destroy(
                    gameObject,
                    destroyDelay);
            }
            else if (!disableOnDeath)
            {
                Destroy(gameObject);
            }
        }
    }
}