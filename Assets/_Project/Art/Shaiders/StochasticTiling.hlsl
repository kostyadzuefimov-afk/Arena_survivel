#ifndef STOCHASTIC_TILING_INCLUDED
#define STOCHASTIC_TILING_INCLUDED

void StochasticTiling_float(float2 UV, float Tiling, float RotationAmount, float OffsetAmount, out float2 OutUV)
{
    // 1. Масштабируем UV (создаем сетку)
    float2 scaledUV = UV * Tiling;

    // 2. Получаем ID ячейки и локальные координаты внутри ячейки
    float2 cellID = floor(scaledUV);
    float2 localUV = frac(scaledUV);

    // 3. Генерируем псевдослучайное число на основе ID ячейки
    // (магические числа - это стандартный быстрый хэш)
    float random = frac(sin(dot(cellID, float2(12.9898, 78.233))) * 43758.5453);
    float random2 = frac(sin(dot(cellID, float2(39.3468, 11.135))) * 24634.6345);

    // 4. Считаем угол поворота (от 0 до 2*PI)
    float angle = random * 6.2831853 * RotationAmount;
    
    // 5. Создаем матрицу поворота
    float s = sin(angle);
    float c = cos(angle);
    float2x2 rotationMatrix = float2x2(c, -s, s, c);

    // 6. Поворачиваем локальные UV вокруг центра ячейки (0.5, 0.5)
    float2 centeredUV = localUV - 0.5;
    float2 rotatedUV = mul(rotationMatrix, centeredUV);
    rotatedUV += 0.5;

    // 7. Добавляем случайное смещение
    float2 randomOffset = float2(random, random2) - 0.5;
    rotatedUV += randomOffset * OffsetAmount;

    // 8. Склеиваем ячейку обратно
    OutUV = (cellID + rotatedUV) / Tiling;
}

#endif