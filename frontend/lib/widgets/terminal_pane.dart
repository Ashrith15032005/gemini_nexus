import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../screens/workspace_screen.dart';

class TerminalPane extends StatelessWidget {
  const TerminalPane({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<WorkspaceState>(
      builder: (context, state, _) {
        return Container(
          color: Color(0xFF1E1E1E),
          child: Column(
            children: [
              // Terminal header
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Color(0xFF2D2D2D),
                  border: Border(bottom: BorderSide(color: Colors.grey[800]!)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.terminal, color: Colors.greenAccent, size: 16),
                    SizedBox(width: 8),
                    Text(
                      'Terminal',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Spacer(),
                    IconButton(
                      onPressed: () => state.clearTerminal(),
                      icon: Icon(Icons.clear_all, size: 16),
                      tooltip: 'Clear terminal',
                      constraints: BoxConstraints(),
                      padding: EdgeInsets.all(4),
                    ),
                  ],
                ),
              ),
              
              // Terminal output
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(12),
                  child: SelectableText(
                    state.terminalOutput,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: Colors.greenAccent[100],
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}