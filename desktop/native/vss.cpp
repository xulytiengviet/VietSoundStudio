// SPDX-License-Identifier: MIT
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>
#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#ifndef _Frees_ptr_opt_
#define _Frees_ptr_opt_
#endif
#if defined(__MINGW32__) && !defined(_stdcall)
#define _stdcall __stdcall
#endif
#endif
#include <onnxruntime_cxx_api.h>

#ifdef _WIN32
#define VSS_EXPORT extern "C" __declspec(dllexport)
#else
#define VSS_EXPORT extern "C" __attribute__((visibility("default")))
#endif

namespace {
using Ids = std::vector<int64_t>;
using Dictionary = std::unordered_map<std::string, Ids>;
using Sink = int (*)(const int16_t*, int, int, int);
namespace fs = std::filesystem;

Dictionary load(const fs::path& path) {
    Dictionary dict;
    std::ifstream file(path);
    std::string line;
    while (std::getline(file, line)) {
        std::istringstream in(line);
        std::string word;
        in >> word;
        Ids ids;
        int id;
        while (in >> id) {
            if (id < 3 || id > 255 || ids.size() >= 48) throw std::runtime_error("id");
            ids.push_back(id);
        }
        if (!in.eof() || word.empty() || ids.empty() || !dict.emplace(word, ids).second)
            throw std::runtime_error("lexicon");
    }
    if (dict.size() < 10000) throw std::runtime_error("missing table");
    return dict;
}

struct Segment {
    Ids ids;
    int pause;
};

// Tokenization expects NFC, lowercase text, punctuation separated by spaces.
std::vector<Segment> split(const Dictionary& dict, const std::string& text) {
    std::vector<Segment> plan;
    Ids ids{1, 0};
    auto append = [&](int64_t id) { ids.push_back(id); ids.push_back(0); };
    auto finish = [&](int punct, int pause) {
        if (ids.size() == 2) return;
        if (punct) append(punct);
        ids.push_back(2);
        plan.push_back({std::move(ids), pause});
        ids = {1, 0};
    };
    auto add = [&](const Ids& phones) {
        if (ids.size() + phones.size() * 2 > 320) finish(8, 90);
        if (ids.size() > 2) append(3);
        for (auto id : phones) append(id);
    };
    std::istringstream in(text);
    std::string word;
    while (in >> word) {
        if (word == "." || word == "!" || word == "?") {
            finish(word == "." ? 10 : word == "!" ? 4 : 13, 240);
        } else if (word == ",") {
            if (ids.size() > 175) finish(8, 140);
            else if (ids.size() > 2 && ids[ids.size()-2] != 8) append(8);
        } else if (auto it = dict.find(word); it != dict.end()) {
            add(it->second);
        } else {
            // Spell out unfamiliar acronyms rather than dropping a whole word.
            for (size_t i=0; i<word.size();) {
                size_t end = i + 1;
                while (end < word.size() && (word[end] & 0xc0) == 0x80) ++end;
                auto letter = dict.find(word.substr(i, end-i));
                if (letter == dict.end()) throw std::invalid_argument("unsupported character");
                add(letter->second);
                i = end;
            }
        }
    }
    finish(10, 0);
    return plan;
}

class Voice {
    Ort::Env env{ORT_LOGGING_LEVEL_ERROR, "VSS"};
    Ort::Session session{nullptr};
    Ort::MemoryInfo mem{Ort::MemoryInfo::CreateCpu(OrtArenaAllocator, OrtMemTypeDefault)};
public:
    explicit Voice(const fs::path& model) {
        env.DisableTelemetryEvents();
        Ort::SessionOptions opt;
        opt.SetIntraOpNumThreads(2);
        opt.SetInterOpNumThreads(1);
        opt.DisableCpuMemArena();
        opt.SetGraphOptimizationLevel(GraphOptimizationLevel::ORT_ENABLE_EXTENDED);
        session = Ort::Session(env, model.c_str(), opt);
    }
    std::vector<int16_t> synthesize(Ids& ids, float speed, int silence) {
        int64_t n = static_cast<int64_t>(ids.size());
        int64_t shape[] = {1, n}, one = 1, three = 3;
        float scales[] = {0.667f, 1.f / speed, 0.8f};
        Ort::Value inputs[] = {
            Ort::Value::CreateTensor<int64_t>(mem, ids.data(), ids.size(), shape, 2),
            Ort::Value::CreateTensor<int64_t>(mem, &n, 1, &one, 1),
            Ort::Value::CreateTensor<float>(mem, scales, 3, &three, 1)};
        const char* names[] = {"input", "input_lengths", "scales"};
        const char* outputs[] = {"output"};
        auto data = session.Run(Ort::RunOptions{nullptr}, names, inputs, 3, outputs, 1);
        auto count = data[0].GetTensorTypeAndShapeInfo().GetElementCount();
        if (!count || count > 22050 * 90) throw std::runtime_error("duration");
        auto* samples = data[0].GetTensorData<float>();
        float peak = 0.01f;
        for (size_t i = 0; i < count; ++i) {
            if (!std::isfinite(samples[i])) throw std::runtime_error("nonfinite");
            peak = std::max(peak, std::abs(samples[i]));
        }
        std::vector<int16_t> pcm(count + 22050 * silence / 1000, 0);
        for (size_t i = 0; i < count; ++i) {
            auto fade = std::min({i, count - i - 1, size_t(110)}) / 110.f;
            pcm[i] = static_cast<int16_t>(samples[i] * fade * (30000.f / peak));
        }
        return pcm;
    }
};
}

// A synchronous call, no managed pointer retained. Null samples signal progress only.
VSS_EXPORT int vss_render(const char* root, const char* text, float speed, Sink sink) noexcept {
    if (!root || !text || !sink || !(speed >= .65f && speed <= 1.5f)) return 1;
    try {
        std::string utf8(text);
        if (utf8.size() > 100000) return 1;
        auto dir = fs::u8path(root);
        auto plan = split(load(dir / "vi.tsv"), utf8);
        if (plan.empty()) return 1;
        int total = static_cast<int>(plan.size());
        if (!sink(nullptr, 0, 0, total)) return 2;
        Voice voice(dir / "vi.int8.onnx");
        for (int i = 0; i < total; ++i) {
            auto audio = voice.synthesize(plan[i].ids, speed, i+1 == total ? 0 : plan[i].pause);
            if (!sink(audio.data(), static_cast<int>(audio.size()), i+1, total)) return 2;
        }
        return 0;
    } catch (const std::invalid_argument&) { return 1; }
      catch (const Ort::Exception&) { return 3; }
      catch (...) { return 4; }
}
