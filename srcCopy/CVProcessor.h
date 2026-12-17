#pragma once
#include <godot_cpp/classes/camera3d.hpp>
#include <godot_cpp/classes/image.hpp>
#include <godot_cpp/classes/viewport.hpp>
#include <godot_cpp/classes/texture.hpp>
#include <godot_cpp/classes/viewport_texture.hpp>

#include <opencv2/opencv.hpp>
#include <opencv2/dnn/dnn.hpp>
#include <mutex>
#include <atomic>

enum ClassObject { RED, YELLOW, GREEN, STOP, PEDESTRIAN, NONE };

struct DetectedObject
{
    ClassObject object = ClassObject::NONE;
    float distance = 0;
};

namespace godot {

class CVProcessor : public Camera3D
{
    GDCLASS(CVProcessor, Camera3D)

private:
    void ProcessFrame();

	//These are used for calculating the object distance from the detected bounding box height,
	//through distance = constant / boundingBoxHeight. Index corresponds to class where red = 0, yellow = 1...
    //Was calculated during image capture through constant = actualDistance * boundingBoxHeight and taking the average constant value
    const float distanceConstants[5] = {3421.8f, 3420.1f, 3414.4f, 4420.7f, 3520.7f};
    const float triggerTime = 0.0165f;
    float workClock = 0;
    cv::dnn::Net net;
    
    std::mutex mutex;
    std::atomic<bool> isIdle{true};
    long workerThreadID = -1;
    int frameIDCounter = 0;
    int processedFrameID = 0;

    cv::Mat frameBuffer;
    cv::Mat processingFrameBuffer;
    std::vector<cv::Mat> outputs;

protected:
    static void _bind_methods();

public:
    CVProcessor() = default;
    ~CVProcessor() = default;

    DetectedObject detectedObject = {};

    void _ready() override;
    void _process(double delta) override;
};

}