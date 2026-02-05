import Foundation
import MCP

@main
struct A11yMCPServer {
    static func main() async throws {
        let server = Server(
            name: "a11y-mcp",
            version: "1.0.0",
            capabilities: .init(
                tools: .init(listChanged: false)
            )
        )

        // Register tool listing
        await server.withMethodHandler(ListTools.self) { _ in
            let tools = await ToolRegistry.mcpTools()
            return .init(tools: tools, nextCursor: nil)
        }

        // Register tool execution
        await server.withMethodHandler(CallTool.self) { params in
            do {
                let result = try await MainActor.run {
                    try ToolRegistry.dispatch(name: params.name, arguments: params.arguments)
                }
                return .init(content: [.text(result)], isError: false)
            } catch {
                let errorMessage = String(describing: error)
                return .init(content: [.text(errorMessage)], isError: true)
            }
        }

        // Start the server with stdio transport
        let transport = StdioTransport()
        try await server.start(transport: transport)
        await server.waitUntilCompleted()
    }
}
