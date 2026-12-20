import Compression
import Foundation

/// A minimal, read-only ZIP reader for Office Open XML packages (DOCX).
///
/// Uses only Foundation and Apple's Compression framework. Supports "stored" and "deflate"
/// entries, which covers documents written by Word, Pages and Google Docs. ZIP64 and
/// encrypted archives are rejected.
nonisolated struct ZipArchiveReader {
    nonisolated struct Entry: Sendable {
        let path: String
        let compressionMethod: UInt16
        let compressedSize: Int
        let uncompressedSize: Int
        let localHeaderOffset: Int
        let isEncrypted: Bool
    }

    enum ReadError: Error, Equatable {
        case notAnArchive
        case unsupportedArchive
        case entryNotFound(String)
        case corruptEntry(String)
    }

    /// Guards against decompression bombs; real DOCX XML parts are far smaller.
    static let maximumEntrySize = 200 * 1024 * 1024

    private let bytes: [UInt8]
    let entries: [Entry]

    init(data: Data) throws(ReadError) {
        bytes = [UInt8](data)
        entries = try Self.readCentralDirectory(bytes)
    }

    func contents(of path: String) throws(ReadError) -> Data {
        guard let entry = entries.first(where: { $0.path == path }) else { throw .entryNotFound(path) }
        guard !entry.isEncrypted, entry.uncompressedSize <= Self.maximumEntrySize else { throw .unsupportedArchive }

        let header = entry.localHeaderOffset
        guard header + 30 <= bytes.count, Self.uint32(bytes, at: header) == 0x0403_4B50 else {
            throw .corruptEntry(path)
        }
        let nameLength = Int(Self.uint16(bytes, at: header + 26))
        let extraLength = Int(Self.uint16(bytes, at: header + 28))
        let start = header + 30 + nameLength + extraLength
        let end = start + entry.compressedSize
        guard start <= end, end <= bytes.count else { throw .corruptEntry(path) }
        let compressed = bytes[start..<end]

        switch entry.compressionMethod {
        case 0:
            return Data(compressed)
        case 8:
            return try Self.inflate(compressed, expectedSize: entry.uncompressedSize, path: path)
        default:
            throw .unsupportedArchive
        }
    }

    // MARK: - Parsing

    private static func readCentralDirectory(_ bytes: [UInt8]) throws(ReadError) -> [Entry] {
        // The end-of-central-directory record is 22 bytes plus an optional comment (≤ 65 535 bytes).
        guard bytes.count >= 22 else { throw .notAnArchive }
        let searchStart = max(0, bytes.count - 22 - 65_535)
        var eocd: Int?
        var index = bytes.count - 22
        while index >= searchStart {
            if uint32(bytes, at: index) == 0x0605_4B50 { eocd = index; break }
            index -= 1
        }
        guard let eocd else { throw .notAnArchive }

        let entryCount = Int(uint16(bytes, at: eocd + 10))
        let directoryOffset = Int(uint32(bytes, at: eocd + 16))
        guard entryCount != 0xFFFF, directoryOffset != 0xFFFF_FFFF else { throw .unsupportedArchive }

        var entries: [Entry] = []
        entries.reserveCapacity(entryCount)
        var cursor = directoryOffset
        for _ in 0..<entryCount {
            guard cursor + 46 <= bytes.count, uint32(bytes, at: cursor) == 0x0201_4B50 else {
                throw .notAnArchive
            }
            let flags = uint16(bytes, at: cursor + 8)
            let method = uint16(bytes, at: cursor + 10)
            let compressedSize = Int(uint32(bytes, at: cursor + 20))
            let uncompressedSize = Int(uint32(bytes, at: cursor + 24))
            let nameLength = Int(uint16(bytes, at: cursor + 28))
            let extraLength = Int(uint16(bytes, at: cursor + 30))
            let commentLength = Int(uint16(bytes, at: cursor + 32))
            let localOffset = Int(uint32(bytes, at: cursor + 42))
            let nameStart = cursor + 46
            guard nameStart + nameLength <= bytes.count else { throw .notAnArchive }
            let path = String(decoding: bytes[nameStart..<(nameStart + nameLength)], as: UTF8.self)

            entries.append(Entry(
                path: path,
                compressionMethod: method,
                compressedSize: compressedSize,
                uncompressedSize: uncompressedSize,
                localHeaderOffset: localOffset,
                isEncrypted: flags & 0x1 != 0
            ))
            cursor = nameStart + nameLength + extraLength + commentLength
        }
        return entries
    }

    /// ZIP "deflate" is raw DEFLATE, which is what `COMPRESSION_ZLIB` decodes.
    private static func inflate(_ source: ArraySlice<UInt8>, expectedSize: Int, path: String) throws(ReadError) -> Data {
        guard expectedSize > 0 else { return Data() }
        guard !source.isEmpty else { throw .corruptEntry(path) }

        var destination = [UInt8](repeating: 0, count: expectedSize)
        let decodedCount = source.withUnsafeBufferPointer { sourceBuffer in
            destination.withUnsafeMutableBufferPointer { destinationBuffer in
                compression_decode_buffer(
                    destinationBuffer.baseAddress!, destinationBuffer.count,
                    sourceBuffer.baseAddress!, sourceBuffer.count,
                    nil, COMPRESSION_ZLIB
                )
            }
        }
        guard decodedCount == expectedSize else { throw .corruptEntry(path) }
        return Data(destination)
    }

    private static func uint16(_ bytes: [UInt8], at offset: Int) -> UInt16 {
        guard offset + 2 <= bytes.count else { return 0 }
        return UInt16(bytes[offset]) | UInt16(bytes[offset + 1]) << 8
    }

    private static func uint32(_ bytes: [UInt8], at offset: Int) -> UInt32 {
        guard offset + 4 <= bytes.count else { return 0 }
        return UInt32(bytes[offset])
            | UInt32(bytes[offset + 1]) << 8
            | UInt32(bytes[offset + 2]) << 16
            | UInt32(bytes[offset + 3]) << 24
    }
}
