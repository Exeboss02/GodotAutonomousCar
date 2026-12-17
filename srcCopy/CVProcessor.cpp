#include "CVProcessor.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/classes/project_settings.hpp>
#include <godot_cpp/classes/worker_thread_pool.hpp>

void godot::CVProcessor::ProcessFrame()
{
    {
        std::lock_guard<std::mutex> lock(this->mutex);
        this->processingFrameBuffer = cv::dnn::blobFromImage(this->frameBuffer, 1.0 / 255.0, cv::Size(640, 640), cv::Scalar(0, 0, 0), true, false);
    }

    this->net.setInput(this->processingFrameBuffer);
    this->net.forward(this->outputs, this->net.getUnconnectedOutLayersNames());

    //I will add further processing later

    this->isIdle = true;
}

void godot::CVProcessor::_bind_methods()
{
    ClassDB::bind_method(D_METHOD("process_frame"), &CVProcessor::ProcessFrame);
}

void godot::CVProcessor::_ready()
{
    String abs = godot::ProjectSettings::get_singleton()->globalize_path("res://YOLOModel/best.onnx");
    this->net = cv::dnn::readNetFromONNX(abs.utf8().get_data());

    bool dGPU = cv::cuda::getCudaEnabledDeviceCount() > 0;

    if(dGPU)
    {
        this->net.setPreferableBackend(cv::dnn::DNN_BACKEND_CUDA);
        this->net.setPreferableTarget(cv::dnn::DNN_TARGET_CUDA);
    }
    else
    {
        this->net.setPreferableBackend(cv::dnn::DNN_BACKEND_OPENCV);
        this->net.setPreferableTarget(cv::dnn::DNN_TARGET_CPU);
    }
}

void godot::CVProcessor::_process(double delta)
{
    this->workClock += delta;

    if(this->workClock >= this->triggerTime)
    {
        Ref<Image> image = get_viewport()->get_texture()->get_image();
        PackedByteArray imageBytes = image->get_data();

        {
            std::lock_guard<std::mutex> lock(this->mutex);
            this->frameBuffer = cv::Mat(image->get_height(), image->get_width(), CV_8UC4, imageBytes.ptrw()).clone();
            cv::cvtColor(this->frameBuffer, this->frameBuffer, cv::COLOR_RGBA2BGR);
        }

        this->frameIDCounter = (this->frameIDCounter + 1) % 2;
        this->workClock = 0;
    }

    if(this->isIdle && this->processedFrameID != this->frameIDCounter)
    {
        this->isIdle = false;
        this->processedFrameID = this->frameIDCounter;
        this->workerThreadID = godot::WorkerThreadPool::get_singleton()->add_task(Callable(this, "process_frame"));
    }
}
