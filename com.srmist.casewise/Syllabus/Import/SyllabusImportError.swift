import Foundation

nonisolated enum SyllabusImportError: LocalizedError, Equatable, Sendable {
    case unsupportedFormat(fileExtension: String)
    case legacyWordDocument
    case fileTooLarge(byteCount: Int)
    case scanTooLarge(byteCount: Int)
    case emptyFile
    case unreadableFile
    case invalidPDF
    case passwordProtectedPDF
    case invalidDOCX
    case scanFailed
    case noTextFound
    case noStructureFound

    var errorDescription: String? {
        switch self {
        case .unsupportedFormat(let fileExtension):
            let name = fileExtension.isEmpty ? "This file type" : ".\(fileExtension.lowercased()) files"
            return "\(name) can't be used. Choose a PDF or DOCX syllabus."
        case .legacyWordDocument:
            return "Older Word (.doc) files can't be read on iPhone or iPad. Open the file in Word or Pages, save it as DOCX or PDF, then choose it again."
        case .fileTooLarge(let byteCount):
            return "This file is \(Self.format(byteCount)). Choose a syllabus no larger than \(Self.format(SyllabusFileFormat.maximumByteCount))."
        case .scanTooLarge(let byteCount):
            return "The scan is \(Self.format(byteCount)), which is over the \(Self.format(SyllabusFileFormat.maximumByteCount)) limit. Scan fewer pages."
        case .emptyFile:
            return "This file is empty."
        case .unreadableFile:
            return "CaseWise couldn't open this file. Check that it has finished downloading, then try again."
        case .invalidPDF:
            return "This PDF appears to be damaged and couldn't be opened."
        case .passwordProtectedPDF:
            return "This PDF is password protected. Remove the password, then choose it again."
        case .invalidDOCX:
            return "This DOCX file appears to be damaged and couldn't be read."
        case .scanFailed:
            return "The scanned pages couldn't be processed. Please scan again."
        case .noTextFound:
            return "No readable text was found. Choose a clearer scan or a text-based PDF."
        case .noStructureFound:
            return "CaseWise couldn't find subjects, units or topics in this document. Check that it is your university syllabus."
        }
    }

    private static func format(_ byteCount: Int) -> String {
        Int64(byteCount).formatted(.byteCount(style: .file))
    }
}
