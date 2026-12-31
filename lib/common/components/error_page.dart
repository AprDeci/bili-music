import 'package:bilimusic/common/components/status_view.dart';
import 'package:flutter/material.dart';
import 'package:kubai_icons/line.dart';

class ErrorPage extends StatelessWidget {
  const ErrorPage({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: StatusView(
        icon: KubaiLineIcons.circleAlert,
        title: message ?? '页面不存在',
      ),
    );
  }
}
