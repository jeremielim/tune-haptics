import AVFoundation
import SwiftUI

struct RecorderView: View {
    @State private var isRecording = false
    @State private var recorder: AVAudioRecorder?

    var body: some View {
        VStack(spacing: 16) {
            Text(isRecording ? "Recording" : "Voice memo")
            Button {
                isRecording ? stop() : start()
            } label: {
                Image(systemName: isRecording ? "stop.circle.fill" : "record.circle")
                    .font(.system(size: 72))
            }
        }
    }

    private func start() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default)
        try? session.setActive(true)
        let url = FileManager.default.temporaryDirectory.appending(path: "memo.m4a")
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100, AVNumberOfChannelsKey: 1]
        recorder = try? AVAudioRecorder(url: url, settings: settings)
        recorder?.record()
        isRecording = true
    }

    private func stop() {
        recorder?.stop()
        recorder = nil
        isRecording = false
    }
}
