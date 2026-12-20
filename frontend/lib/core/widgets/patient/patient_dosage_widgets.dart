import 'package:frontend/core/config/app_properties.dart';
import 'package:flutter/material.dart';
import 'package:frontend/core/constants/layout.dart';

class DosageDateCard extends StatelessWidget {
  final String date;
  final VoidCallback onTap;
  final bool isClickable;

  const DosageDateCard({
    super.key,
    required this.date,
    required this.onTap,
    this.isClickable = true,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 110;

        return Semantics(
          button: true,
          enabled: isClickable,
          label: AppCopy.label('Mark missed dose for {value1} as taken', {'value1': (date).toString()}),
          child: Material(
            color: isClickable ? Colors.white : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(AppSpacing.xs),
            child: InkWell(
              onTap: isClickable ? onTap : null,
              borderRadius: BorderRadius.circular(AppSpacing.xs),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 10 : PortalLayout.cardPadding,
                  vertical: PortalLayout.itemGap,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.xs),
                  border: Border.all(
                    color: isClickable
                        ? Colors.grey.shade300
                        : Colors.grey.shade200,
                  ),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    date,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isClickable
                          ? Colors.black87
                          : Colors.grey.shade500,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class DosageSection extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  const DosageSection({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ??
          const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          if (subtitle != null) ...[
            PortalLayout.metaSpacer,
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ],
          PortalLayout.itemSpacer,
          ...children,
        ],
      ),
    );
  }
}
