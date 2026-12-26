import 'package:flutter/material.dart';

class DialogUtils {
  Future<T?> showElasticDialog<T>({
    required BuildContext context,
    bool barrierDismissible = true,
    Color barrierColor = Colors.black54,
    RouteSettings? routeSettings,
    required WidgetBuilder builder,
  }) {
    return showGeneralDialog<T?>(
      context: context,
      pageBuilder: (BuildContext buildContext, Animation<double> animation, Animation<double> secondaryAnimation) {
        final Widget pageChild = Builder(builder: builder);
        return pageChild;
      },
      barrierDismissible: barrierDismissible,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: barrierColor,
      routeSettings: routeSettings,
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: _buildDialogTransitions,
    );
  }

  Widget _buildDialogTransitions(
      BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: Curves.easeOut,
      ),
      child: child,
    );
  }
}
