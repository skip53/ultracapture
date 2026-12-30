#pragma once
#include <stdint.h>
typedef struct { int id; float x,y; } PointSample;
typedef void (*Receiver)(int kind, const PointSample *data, int count, double time);
int touchStart(Receiver receiver);
void touchStop(void);
void watchDevices(void (*changed)(void));
