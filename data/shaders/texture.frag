#version 330 core

out vec4 FragColor;

in vec2 TexCoord;
in vec3 worldPos;

// texture samplers
uniform sampler2D texture1;

uniform vec3 cameraPos;
uniform bool grayscale;
uniform bool gold;
uniform float colormult;
uniform vec4 color_pass;
uniform bool distance_pass;

void main()
{
    vec4 color = texture(texture1, TexCoord);

    color.rgb *= colormult;
    if (color.a < 0.1) {
        discard;
    }
    
    if (grayscale) {
        float gray = dot(color.rgb, vec3(0.299, 0.587, 0.114));
        color = vec4(vec3(gray), color.a);
    } else if (gold) {
        float lum = dot(color.rgb, vec3(0.299, 0.587, 0.114));

        lum = pow(lum, 0.5);

        vec3 goldTint = vec3(1.0, 0.843, 0.0);
        vec3 goldRGB  = goldTint * lum;
        vec3 mixed    = mix(color.rgb, goldRGB, 0.9);
        color      = vec4(mixed, color.a);
    }
    color *= color_pass;

    if (distance_pass) {
        float dist = length(worldPos - cameraPos);    
        float diff = smoothstep(1.0, 10.0, dist) * 0.5;
        color *= vec4(1.0 - diff, 1.0 - diff, 1.0 - diff, 1.0);
    }
    
    FragColor = color;
}
