//
//  ContentView.swift
//  FitsHeaderEditor
//
//  Created by Marshall Long on 6/25/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct KeywordPair: Identifiable {
    let id = UUID()
    var keyword: String = ""
    var value: String = ""
}

struct ResultLine: Identifiable, Sendable {
    let id = UUID()
    let text: String
    let isError: Bool
}

struct ContentView: View {
    @State private var pathPrefix: String = ""
    @State private var droppedFileName: String = ""
    @State private var selectedFilter: String = ""
    @State private var keywordPairs: [KeywordPair] = []
    @State private var results: [ResultLine] = []
    @State private var isRunning: Bool = false
    @State private var isDragging: Bool = false

    let filterOptions = [
        "",
        "NONE",
        "RADIAN",
        "OPTOLONG L-EXTREME",
        "OPTOLONG L-SYNERGY",
        "BAADER UHC-S NEBULA",
        "LIGHT POLLUTION",
        "UV-IR CUT"
    ]

    let scriptPath = "/Users/mblong/Cloud-Drive/astro/commonMacros/addFitsKeyword.py"

    var hasOperations: Bool {
        if !selectedFilter.isEmpty { return true }
        return keywordPairs.contains {
            !$0.keyword.trimmingCharacters(in: .whitespaces).isEmpty &&
            !$0.value.trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("FITS Header Editor")
                .font(.title2)
                .fontWeight(.semibold)

            // Drop zone
            dropZoneView

            // Editable path prefix
            HStack {
                Text("Path prefix:")
                    .foregroundStyle(.secondary)
                    .frame(width: 82, alignment: .trailing)
                TextField("e.g. /path/to/Light_", text: $pathPrefix)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
            }

            Divider()

            // Filter picker
            HStack {
                Text("Filter:")
                    .frame(width: 82, alignment: .trailing)
                Picker("", selection: $selectedFilter) {
                    ForEach(filterOptions, id: \.self) { option in
                        Text(option.isEmpty ? "— no change —" : option).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: 280, alignment: .leading)
                Spacer()
            }

            // Dynamic keyword/value pairs
            VStack(alignment: .leading, spacing: 8) {
                Text("Other Keywords")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach($keywordPairs) { $pair in
                    HStack(spacing: 8) {
                        // Invisible label-width spacer to align with fields above
                        Spacer().frame(width: 82)
                        TextField("KEYWORD", text: $pair.keyword)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 120)
                            .font(.system(.body, design: .monospaced))
                        Text("=")
                            .foregroundStyle(.secondary)
                        TextField("value", text: $pair.value)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(.body, design: .monospaced))
                        Button {
                            keywordPairs.removeAll { $0.id == pair.id }
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack {
                    Spacer().frame(width: 82)
                    Button {
                        keywordPairs.append(KeywordPair())
                    } label: {
                        Label("Add keyword/value pair", systemImage: "plus.circle")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
                    Spacer()
                }
            }

            // Run button
            HStack {
                if !hasOperations && !pathPrefix.isEmpty {
                    Text("Select a filter or add a keyword/value pair.")
                        .foregroundStyle(.secondary)
                        .font(.callout)
                }
                Spacer()
                Button(action: runScript) {
                    HStack(spacing: 6) {
                        if isRunning {
                            ProgressView().scaleEffect(0.75)
                        }
                        Text(isRunning ? "Running…" : "Run")
                    }
                    .frame(minWidth: 80)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(pathPrefix.isEmpty || isRunning || !hasOperations)
            }

            Divider()

            // Output area
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Output")
                        .font(.headline)
                    Spacer()
                    if !results.isEmpty {
                        Button("Clear") { results = [] }
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                            .font(.callout)
                    }
                }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        if results.isEmpty {
                            Text("Output will appear here after running.")
                                .foregroundStyle(.tertiary)
                                .font(.callout)
                                .padding(.vertical, 4)
                        } else {
                            ForEach(results) { line in
                                Text(line.text)
                                    .font(.system(.callout, design: .monospaced))
                                    .foregroundStyle(line.isError ? Color.red : Color.primary)
                                    .textSelection(.enabled)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                }
                .frame(maxHeight: .infinity)
                .background(Color(nsColor: .textBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 1)
                )
            }
        }
        .padding()
        .frame(minWidth: 640, minHeight: 560)
    }

    var dropZoneView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(isDragging
                      ? Color.accentColor.opacity(0.08)
                      : Color(nsColor: .controlBackgroundColor))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(
                            isDragging ? Color.accentColor : Color(nsColor: .separatorColor),
                            style: StrokeStyle(lineWidth: 2, dash: isDragging ? [] : [6, 4])
                        )
                )
                .frame(height: 72)

            if droppedFileName.isEmpty {
                Label("Drop a FITS file here", systemImage: "square.and.arrow.down")
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "doc.fill")
                        .foregroundStyle(.secondary)
                    Text(droppedFileName)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .padding(.horizontal, 16)
            }
        }
        .onDrop(of: [UTType.fileURL], isTargeted: $isDragging) { providers in
            handleDrop(providers: providers)
        }
    }

    func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            let url: URL?
            if let data = item as? Data {
                url = URL(dataRepresentation: data, relativeTo: nil)
            } else {
                url = item as? URL
            }
            guard let fileURL = url else { return }
            DispatchQueue.main.async {
                droppedFileName = fileURL.lastPathComponent
                pathPrefix = fileURL.deletingPathExtension().path
            }
        }
        return true
    }

    func runScript() {
        var operations: [(keyword: String, value: String)] = []

        if !selectedFilter.isEmpty {
            operations.append((keyword: "FILTER", value: selectedFilter))
        }
        for pair in keywordPairs {
            let k = pair.keyword.trimmingCharacters(in: .whitespaces).uppercased()
            let v = pair.value.trimmingCharacters(in: .whitespaces)
            if !k.isEmpty && !v.isEmpty {
                operations.append((keyword: k, value: v))
            }
        }
        guard !operations.isEmpty else { return }

        isRunning = true
        results = [ResultLine(text: "Running…", isError: false)]

        let prefix = pathPrefix
        let script = scriptPath

        Task {
            var allResults: [ResultLine] = []
            for (idx, op) in operations.enumerated() {
                if idx > 0 {
                    allResults.append(ResultLine(text: "", isError: false))
                }
                let lines = await runPython(scriptPath: script, pathPrefix: prefix,
                                            keyword: op.keyword, value: op.value)
                allResults.append(contentsOf: lines)
            }
            results = allResults
            isRunning = false
        }
    }

    func runPython(scriptPath: String, pathPrefix: String, keyword: String, value: String) async -> [ResultLine] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
                process.arguments = ["python3", scriptPath, pathPrefix, keyword, value]

                let outPipe = Pipe()
                let errPipe = Pipe()
                process.standardOutput = outPipe
                process.standardError = errPipe

                var lines: [ResultLine] = []
                do {
                    try process.run()
                    process.waitUntilExit()

                    let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
                    let errData = errPipe.fileHandleForReading.readDataToEndOfFile()

                    if let out = String(data: outData, encoding: .utf8), !out.isEmpty {
                        lines += out.components(separatedBy: "\n")
                            .filter { !$0.isEmpty }
                            .map { ResultLine(text: $0, isError: false) }
                    }
                    if let err = String(data: errData, encoding: .utf8), !err.isEmpty {
                        lines += err.components(separatedBy: "\n")
                            .filter { !$0.isEmpty }
                            .map { ResultLine(text: $0, isError: true) }
                    }
                    if lines.isEmpty {
                        lines = [ResultLine(text: "Done. No output.", isError: false)]
                    }
                } catch {
                    lines = [ResultLine(text: "Failed to launch script: \(error.localizedDescription)", isError: true)]
                }
                continuation.resume(returning: lines)
            }
        }
    }
}

#Preview {
    ContentView()
}
