//
// Widgets custom partagés dans tout le projet Maplenou
//
// Contient :
//   - MknButton       → bouton primaire / outlined avec animation scale + haptic
//   - MknTextField    → champ de saisie avec border animée, toggle password, erreur

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

class MknButton extends StatefulWidget {
final String        label;
final VoidCallback? onTap;
final bool          isLoading;
final bool          outlined;
final Color?        color;
final double        height;
final Widget?       icon;

const MknButton({
super.key,
required this.label,
this.onTap,
this.isLoading = false,
this.outlined  = false,
this.color,
this.height    = 56,
this.icon,
});

@override
State<MknButton> createState() => _MknButtonState();
}

class _MknButtonState extends State<MknButton>
with SingleTickerProviderStateMixin {

late AnimationController _ctrl;

@override
void initState() {
super.initState();
_ctrl = AnimationController(
vsync:      this,
duration:   const Duration(milliseconds: 80),
lowerBound: 0.96,
upperBound: 1.0,
value:      1.0,
);
}

@override
void dispose() { _ctrl.dispose(); super.dispose(); }

void _onTapDown(_) {
HapticFeedback.lightImpact();
_ctrl.reverse();
}
void _onTapUp(_)   => _ctrl.forward();
void _onCancel()   => _ctrl.forward();

@override
Widget build(BuildContext context) {
final cs       = Theme.of(context).colorScheme;
final bg       = widget.color ?? cs.primary;
final disabled = widget.onTap == null || widget.isLoading;

return GestureDetector(
onTapDown:   disabled ? null : _onTapDown,
onTapUp:     disabled ? null : _onTapUp,
onTapCancel: disabled ? null : _onCancel,
onTap:       disabled ? null : widget.onTap,
child: AnimatedBuilder(
animation: _ctrl,
builder: (_, child) => Transform.scale(scale: _ctrl.value, child: child),
child: AnimatedContainer(
duration: AppDuration.fast,
height:   widget.height,
decoration: BoxDecoration(
color: widget.outlined
? Colors.transparent
    : (disabled ? bg.withOpacity(0.5) : bg),
borderRadius: AppRadius.mdAll,
border: widget.outlined
? Border.all(color: bg, width: 1.5)
    : null,
),
child: Center(
child: widget.isLoading
? SizedBox(
width: 22, height: 22,
child: CircularProgressIndicator(
strokeWidth: 2.5,
color: widget.outlined ? bg : Colors.black,
),
)
    : Row(
mainAxisSize: MainAxisSize.min,
children: [
if (widget.icon != null) ...[
widget.icon!,
const SizedBox(width: 8),
],
Text(
widget.label,
style: AppTypography.button.copyWith(
color: widget.outlined ? bg : Colors.black,
),
),
],
),
),
),
),
);
}
}

class MknTextField extends StatefulWidget {
final String                    label;
final String?                   hint;
final TextEditingController?    controller;
final bool                      isPassword;
final String?                   errorText;
final TextInputType             keyboardType;
final TextInputAction           textInputAction;
final void Function(String)?    onChanged;
final void Function(String)?    onSubmitted;
final Widget?                   prefixIcon;
final bool                      autofocus;

const MknTextField({
super.key,
required this.label,
this.hint,
this.controller,
this.isPassword      = false,
this.errorText,
this.keyboardType    = TextInputType.text,
this.textInputAction = TextInputAction.next,
this.onChanged,
this.onSubmitted,
this.prefixIcon,
this.autofocus       = false,
});

@override
State<MknTextField> createState() => _MknTextFieldState();
}

class _MknTextFieldState extends State<MknTextField> {
bool _obscure = true;
bool _focused = false;
late FocusNode _focus;

@override
void initState() {
super.initState();
_focus = FocusNode()
..addListener(() => setState(() => _focused = _focus.hasFocus));
}

@override
void dispose() { _focus.dispose(); super.dispose(); }

@override
Widget build(BuildContext context) {
final cs     = Theme.of(context).colorScheme;
final hasErr = widget.errorText != null;

final borderColor = hasErr
? cs.error
    : _focused ? cs.primary : cs.outline;

return Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [

// Label
Text(
widget.label,
style: AppTypography.labelMedium.copyWith(
color: hasErr
? cs.error
    : _focused ? cs.primary : cs.onSurfaceVariant,
),
),
const SizedBox(height: 8),

// Champ
AnimatedContainer(
duration: AppDuration.fast,
decoration: BoxDecoration(
color:        cs.surfaceContainer,
borderRadius: AppRadius.smAll,
border:       Border.all(color: borderColor, width: 1.5),
),
child: TextField(
controller:      widget.controller,
focusNode:       _focus,
obscureText:     widget.isPassword && _obscure,
keyboardType:    widget.keyboardType,
textInputAction: widget.textInputAction,
autofocus:       widget.autofocus,
onChanged:       widget.onChanged,
onSubmitted:     widget.onSubmitted,
style:           AppTypography.bodyMedium.copyWith(color: cs.onSurface),
cursorColor:     cs.primary,
decoration: InputDecoration(
border:         InputBorder.none,
isDense:        true,
contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
hintText:       widget.hint,
hintStyle:      AppTypography.bodyMedium.copyWith(color: cs.onSurfaceVariant),
prefixIcon: widget.prefixIcon != null
? Padding(
padding: const EdgeInsets.only(left: 14, right: 10),
child:   widget.prefixIcon,
)
    : null,
prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
suffixIcon: widget.isPassword
? GestureDetector(
onTap: () => setState(() => _obscure = !_obscure),
child: Padding(
padding: const EdgeInsets.only(right: 14),
child: Icon(
_obscure
? Icons.visibility_off_outlined
    : Icons.visibility_outlined,
size:  18,
color: cs.onSurfaceVariant,
),
),
)
    : null,
suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
),
),
),

// Erreur
if (hasErr) ...[
const SizedBox(height: 6),
Text(
widget.errorText!,
style: AppTypography.caption.copyWith(color: cs.error),
),
],
],
);
}
}