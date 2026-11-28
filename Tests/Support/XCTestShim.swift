@_exported import Foundation
@_exported import Darwin

public var xcFailures: [String] = []

open class XCTestCase {
    public init() {}
    open func setUp() {}
    open func tearDown() {}
}

private func recordFailure(_ message: String, file: StaticString, line: UInt) {
    xcFailures.append("\(file):\(line): \(message)")
}

public func XCTAssertEqual<T: Equatable>(
    _ expression1: @autoclosure () -> T,
    _ expression2: @autoclosure () -> T,
    _ message: @autoclosure () -> String = "",
    file: StaticString = #filePath,
    line: UInt = #line
) {
    let lhs = expression1()
    let rhs = expression2()
    guard lhs == rhs else {
        recordFailure("XCTAssertEqual failed: \(String(describing: lhs)) != \(String(describing: rhs)) \(message())", file: file, line: line)
        return
    }
}

public func XCTAssertEqual<T: Equatable>(
    _ expression1: @autoclosure () -> T?,
    _ expression2: @autoclosure () -> T?,
    _ message: @autoclosure () -> String = "",
    file: StaticString = #filePath,
    line: UInt = #line
) {
    let lhs = expression1()
    let rhs = expression2()
    guard lhs == rhs else {
        recordFailure("XCTAssertEqual failed: \(String(describing: lhs)) != \(String(describing: rhs)) \(message())", file: file, line: line)
        return
    }
}

public func XCTAssertNil<T>(
    _ expression: @autoclosure () -> T?,
    _ message: @autoclosure () -> String = "",
    file: StaticString = #filePath,
    line: UInt = #line
) {
    let value = expression()
    guard value == nil else {
        recordFailure("XCTAssertNil failed: \(String(describing: value)) \(message())", file: file, line: line)
        return
    }
}

public func XCTAssertNotNil<T>(
    _ expression: @autoclosure () -> T?,
    _ message: @autoclosure () -> String = "",
    file: StaticString = #filePath,
    line: UInt = #line
) {
    let value = expression()
    guard value != nil else {
        recordFailure("XCTAssertNotNil failed \(message())", file: file, line: line)
        return
    }
}

public func XCTAssertTrue(
    _ expression: @autoclosure () -> Bool,
    _ message: @autoclosure () -> String = "",
    file: StaticString = #filePath,
    line: UInt = #line
) {
    guard expression() else {
        recordFailure("XCTAssertTrue failed \(message())", file: file, line: line)
        return
    }
}

public func XCTAssertFalse(
    _ expression: @autoclosure () -> Bool,
    _ message: @autoclosure () -> String = "",
    file: StaticString = #filePath,
    line: UInt = #line
) {
    guard !expression() else {
        recordFailure("XCTAssertFalse failed \(message())", file: file, line: line)
        return
    }
}
