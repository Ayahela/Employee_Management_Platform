import 'package:flutter/material.dart';

extension Nav on BuildContext {
  void push(Widget page) =>
      Navigator.push(this, MaterialPageRoute(builder: (_) => page));
  void pushReplace(Widget page) =>
      Navigator.pushReplacement(this, MaterialPageRoute(builder: (_) => page));
  void pop() => Navigator.pop(this);
}
