//  VideoSettingsSheet.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI
import MediaPlayer
import AVKit

struct VideoSettingsSheet: View {
    
    @ObservedObject var store: DrowseStore
    
    @Environment(\.dismiss) private var dismiss
    
    @AppStorage("Drowse.AdaptiveVideoLightEnabled")
    
    private var adaptiveVideoLightEnabled = false

    private let timerOptions = [15, 30, 45, 60, 90, 120]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 25) {
                    timerSection
                    feedDurationSection
                    ambientLightSection
                    volumeSection
                    fadeSection
                }
                .padding(20)
            }
            .background(CozyTheme.background)
            .navigationTitle("Sleep settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(CozyTheme.warmAccent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Ambient Video Light
    private var ambientLightSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Ambient video light", systemImage: "sun.max")
                .font(.headline)
                .foregroundStyle(CozyTheme.textPrimary)

            Toggle(
                "Soft white edge light",
                isOn: $adaptiveVideoLightEnabled
            )
            .tint(CozyTheme.warmAccent)
            .foregroundStyle(CozyTheme.textPrimary)

            Text(
                "Adds a subtle white glow above and below the video while it plays."
            )
            .font(.caption)
            .foregroundStyle(CozyTheme.textSecondary)
        }
        .padding(16)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }

    // MARK: - Sleep timer

    private var timerSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            Label("Sleep timer", systemImage: "timer")
                .font(.headline)
                .foregroundStyle(CozyTheme.textPrimary)

            HStack {
                Text("Time remaining")
                    .foregroundStyle(CozyTheme.textSecondary)

                Spacer()

                Text(store.formattedSleepTime)
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(CozyTheme.warmAccent)
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ],
                spacing: 10
            ) {
                ForEach(timerOptions, id: \.self) { minutes in
                    Button {
                        store.setSleepTimer(minutes: minutes)
                    } label: {
                        Text("\(minutes) min")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(CozyTheme.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(CozyTheme.elevatedSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 11))
                    }
                    .buttonStyle(.plain)
                }
            }

            Button(role: .destructive) {
                store.cancelSleepTimer()
            } label: {
                Label("Cancel timer", systemImage: "xmark.circle")
                    .font(.subheadline)
            }
            .disabled(store.sleepMinutesRemaining == 0)
        }
        .padding(16)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }

    // MARK: - Feed duration preference

    private var feedDurationSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            Label("Feed preferences", systemImage: "hourglass")
                .font(.headline)
                .foregroundStyle(CozyTheme.textPrimary)

            Text("Choose the maximum video length shown in your Home feed. Searches with an explicit duration can go beyond this limit.")
                .font(.caption)
                .foregroundStyle(CozyTheme.textSecondary)

            let options: [(String, Int)] = [
                ("15 minutes", 15 * 60),
                ("30 minutes", 30 * 60),
                ("45 minutes", 45 * 60),
                ("1 hour", 60 * 60),
                ("2 hours", 2 * 60 * 60),
                ("4 hours", 4 * 60 * 60),
                ("8 hours", 8 * 60 * 60),
                ("Unlimited", 0)
            ]

            LazyVGrid(
                columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ],
                spacing: 9
            ) {
                ForEach(options.indices, id: \.self) { index in
                    let option = options[index]
                    let selected = store.maximumFeedDurationSeconds == option.1
                    Button {
                        store.maximumFeedDurationSeconds = option.1
                    } label: {
                        HStack {
                            Text(option.0)
                            Spacer(minLength: 3)
                            if selected {
                                Image(systemName: "checkmark")
                            }
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(
                            selected ? CozyTheme.warmAccent : CozyTheme.textPrimary
                        )
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .frame(maxWidth: .infinity)
                        .background(
                            selected
                                ? CozyTheme.warmAccent.opacity(0.13)
                                : CozyTheme.elevatedSurface
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }

    // MARK: - System volume

    private var volumeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Device volume", systemImage: "speaker.wave.2")
                .font(.headline)
                .foregroundStyle(CozyTheme.textPrimary)

            Text("Adjust your iPhone's overall media volume.")
                .font(.caption)
                .foregroundStyle(CozyTheme.textSecondary)

            HStack(spacing: 14) {
                SystemVolumeControl()
                    .frame(height: 35)

                AudioRoutePicker()
                    .frame(width: 40, height: 35)
            }
        }
        .padding(16)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }

    // MARK: - Fade settings

    private var fadeSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            Label("Wind down", systemImage: "moon.zzz")
                .font(.headline)
                .foregroundStyle(CozyTheme.textPrimary)

            Toggle(
                "Fade to Black when timer ends",
                isOn: $store.blackoutWhenTimerEnds
            )
            .tint(CozyTheme.warmAccent)
            .foregroundStyle(CozyTheme.textPrimary)

            Text("When the timer ends, Drowse fades to black and pauses the video. Your iPhone's Auto-Lock setting determines when the device locks.")
                .font(.caption)
                .foregroundStyle(CozyTheme.textSecondary)

            HStack {
                Text("Fade transition")
                    .foregroundStyle(CozyTheme.textSecondary)

                Spacer()

                Text("2.5 seconds")
                    .foregroundStyle(CozyTheme.warmAccent)
            }
            .font(.subheadline)
        }
        .padding(16)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 17))
    }
}

// MARK: - Native iOS volume slider

struct SystemVolumeControl: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let volumeView = MPVolumeView(frame: .zero)
        volumeView.showsVolumeSlider = true
        return volumeView
    }

    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}

struct AudioRoutePicker: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView(frame: .zero)
        picker.tintColor = .white
        picker.activeTintColor = UIColor(
            red: 217.0 / 255.0,
            green: 154.0 / 255.0,
            blue: 112.0 / 255.0,
            alpha: 1.0
        )
        return picker
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {

    }
}
