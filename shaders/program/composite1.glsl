/* 
BSL Shaders v10 Series by Capt Tatsu 
https://capttatsu.com 
*/ 

//Settings//
#include "/lib/settings.glsl"

//Fragment Shader///////////////////////////////////////////////////////////////////////////////////
#ifdef FSH

//Varyings//
varying vec2 texCoord;
varying vec3 sunVec, upVec;

//Uniforms//
uniform int isEyeInWater;
uniform int worldTime;

uniform float blindFactor, darknessFactor, frameTimeCounter;
uniform float rainStrength;
uniform float shadowFade;
uniform float timeAngle, timeBrightness;
uniform float viewWidth, viewHeight;

uniform ivec2 eyeBrightnessSmooth;

uniform sampler2D colortex0;
uniform sampler2D colortex1;

//Common Variables//
float eBS = eyeBrightnessSmooth.y / 240.0;
float sunVisibility  = clamp(dot( sunVec, upVec) * 10.0 + 0.5, 0.0, 1.0);

vec2 vlOffsets[4] = vec2[4](
	vec2( 1.5,  0.5),
	vec2(-0.5,  1.5),
	vec2(-1.5, -0.5),
	vec2( 0.5, -1.5)
);

//Program//
void main() {
    vec4 color = texture2D(colortex0, texCoord.xy);
	
	// === 体积光（增强） ===
	vec3 vl = texture2D(colortex1, texCoord.xy + vlOffsets[0] / vec2(viewWidth, viewHeight)).rgb;
		 vl+= texture2D(colortex1, texCoord.xy + vlOffsets[1] / vec2(viewWidth, viewHeight)).rgb;
		 vl+= texture2D(colortex1, texCoord.xy + vlOffsets[2] / vec2(viewWidth, viewHeight)).rgb;
		 vl+= texture2D(colortex1, texCoord.xy + vlOffsets[3] / vec2(viewWidth, viewHeight)).rgb;
		 vl *= vl; vl *= vl; vl *= 0.25;  // 体积光增强（原0.125）

	color.rgb += vl;
	
	// === 颜色滤镜：暖色调 ===
	color.rgb *= vec3(1.1, 0.95, 0.85);
	
	// === 饱和度调整 ===
	float saturation = 1.15;
	float lum = dot(color.rgb, vec3(0.299, 0.587, 0.114));
	color.rgb = mix(vec3(lum), color.rgb, saturation);
	
	// === 对比度增强 ===
	float contrast = 1.05;
	color.rgb = (color.rgb - 0.5) * contrast + 0.5;
	
	// === 暗角效果（Vignette） ===
	vec2 center = texCoord - 0.5;
	float vignette = 1.0 - dot(center, center) * 0.6;
	color.rgb *= vignette;
	
	// === 边缘光（Rim Light） ===
	float rim = 1.0 - abs(texCoord.y - 0.5) * 2.0;
	rim = pow(max(rim, 0.0), 2.0);
	color.rgb += vec3(0.3, 0.5, 1.0) * rim * 0.08;
	
	// === 轻微颗粒感（Film Grain） ===
	float noise = fract(sin(dot(texCoord * 200.0 + frameTimeCounter * 5.0, 
	                     vec2(12.9898, 78.233))) * 43758.5453);
	color.rgb += (noise - 0.5) * 0.01;
	
	// === 颜色限制 ===
	color.rgb = clamp(color.rgb, 0.0, 1.0);
	
	/*DRAWBUFFERS:0*/
	gl_FragData[0] = color;
}

#endif

//Vertex Shader/////////////////////////////////////////////////////////////////////////////////////
#ifdef VSH

//Varyings//
varying vec2 texCoord;
varying vec3 sunVec, upVec;

//Uniforms//
uniform float timeAngle;

uniform mat4 gbufferModelView;

//Program//
void main() {
	texCoord = gl_MultiTexCoord0.xy;
	
	gl_Position = ftransform();

	const vec2 sunRotationData = vec2(cos(sunPathRotation * 0.01745329251994), -sin(sunPathRotation * 0.01745329251994));
	#ifndef END
	float ang = fract(timeAngle - 0.25);
	#else
	#if defined IS_IRIS || MC_VERSION < 12111
	float ang = 0.0;
	#else
	float ang = 0.5;
	#endif
	#endif
	ang = (ang + (cos(ang * 3.14159265358979) * -0.5 + 0.5 - ang) / 3.0) * 6.28318530717959;
	sunVec = normalize((gbufferModelView * vec4(vec3(-sin(ang), cos(ang) * sunRotationData) * 2000.0, 1.0)).xyz);

	upVec = normalize(gbufferModelView[1].xyz);
}

#endif