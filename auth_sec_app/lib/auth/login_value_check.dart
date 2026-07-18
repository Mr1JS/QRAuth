import 'package:flutter/material.dart';

class LoginValueCheck extends StatefulWidget {
  const LoginValueCheck({
    super.key,
    required this.isLoading,
    required this.callback,
    required this.notLoadingText,
    required this.loadingText,
  });

  final ValueNotifier<bool> isLoading; // the ValueNotifer from the widget
  final VoidCallback
      callback; // Action that would happend after Notifer updates
  final Text notLoadingText; // button text when not loading
  final Widget loadingText; // button text when loading

  @override
  State<LoginValueCheck> createState() => _LoginValueCheckState();
}

class _LoginValueCheckState extends State<LoginValueCheck> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isLoading,
      builder: (context, isloading, child) {
        return ElevatedButton(
          onPressed: isloading
              ? null // if the status of Notifier is true
              : widget.callback, // if the status of Notifier is false
          child: isloading
              ? widget.loadingText // loading text for the button
              : widget.notLoadingText,
        );
      },
    );
  }
}
