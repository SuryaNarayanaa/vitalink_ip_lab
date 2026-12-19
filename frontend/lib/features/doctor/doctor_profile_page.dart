import 'package:flutter/material.dart';
import 'package:flutter_tanstack_query/flutter_tanstack_query.dart';
import 'package:frontend/core/config/app_properties.dart';
import 'package:frontend/core/di/app_dependencies.dart';
import 'package:frontend/core/query/doctor_query_keys.dart';
import 'package:frontend/core/widgets/index.dart';
import 'package:frontend/features/doctor/data/doctor_repository.dart';
import 'package:frontend/features/doctor/models/doctor_profile_model.dart';

class DoctorProfilePage extends StatelessWidget {
  final DoctorRepository? repository;

  const DoctorProfilePage({super.key, this.repository});

  @override
  Widget build(BuildContext context) {
    AppProperties.watch(context);
    final DoctorRepository repo =
        repository ?? AppDependencies.doctorRepository;

    return ColoredBox(
      color: ProfilePalette.canvas,
      child: UseQuery<DoctorProfileModel>(
        options: QueryOptions<DoctorProfileModel>(
          queryKey: DoctorQueryKeys.profile(),
          queryFn: repo.getDoctorProfile,
        ),
        builder: (context, query) {
          // PageSkeleton owns its own SingleChildScrollView — never nest it
          // inside another vertical scrollable (unbounded height assertion).
          if (query.isLoading && !query.hasData) {
            return PageSkeleton(
              cardCount: 3,
              showHeader: false,
              padding: PortalLayout.doctorShellPadding,
            );
          }

          return RefreshIndicator(
            color: ProfilePalette.emerald,
            onRefresh: () async => query.refetch(),
            child: SingleChildScrollView(
              padding: PortalLayout.doctorShellPadding,
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (query.isError) ...[
                    ApiErrorState(
                      error: query.error,
                      onRetry: () => query.refetch(),
                      compact: query.data != null,
                      title: AppCopy.text(
                        'text.could_not_load_profile_358adeb4',
                      ),
                    ),
                    if (query.data != null) PortalLayout.sectionSpacerTight,
                  ],
                  if (query.data != null)
                    DoctorProfileContent(
                      profile: query.data!,
                      repository: repo,
                      onProfileUpdated: () => query.refetch(),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
