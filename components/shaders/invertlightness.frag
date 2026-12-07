/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
} ubuf;

layout(binding = 1) uniform sampler2D source;

// Inverts the lightness of each pixel, and keeps its hue and saturation, so that dark becomes
// light and light becomes dark.
void main() {
    vec4 pixel = texture(source, qt_TexCoord0);
    vec3 color = pixel.rgb / max(pixel.a, 0.0001);

    // The HSL lightness is (max + min) / 2. Moving each channel by 1 - max - min changes it to
    // 1 - lightness, and keeps the differences between the channels, so the hue and saturation.
    float maximum = max(max(color.r, color.g), color.b);
    float minimum = min(min(color.r, color.g), color.b);
    color = clamp(color + (1.0 - maximum - minimum), 0.0, 1.0);

    fragColor = vec4(color * pixel.a, pixel.a) * ubuf.qt_Opacity;
}
