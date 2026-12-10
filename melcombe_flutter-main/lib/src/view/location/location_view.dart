import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/models/place.dart';
import 'package:melcombe/src/view/location/create_location.dart';
import 'package:melcombe/src/view/location/location_detail_page.dart';
import 'package:melcombe/src/view/location/location_notifier.dart';

class LocationScreen extends ConsumerStatefulWidget {
  final Function(PlaceModel)? onLocationSelected;
  final bool isSelectionMode;

  const LocationScreen({
    super.key,
    this.onLocationSelected,
    this.isSelectionMode = false,
  });

  @override
  ConsumerState<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends ConsumerState<LocationScreen> {
  bool _isSearchVisible = false;
  late final ScrollController _scrollController;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _searchController = TextEditingController();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(locationNotifierProvider).locationsStatus.isInitial ||
          ref.read(locationNotifierProvider).locationsStatus.isError ||
          ref.read(locationNotifierProvider).locations.isEmpty) {
        ref.read(locationNotifierProvider.notifier).fetchAllLocations();
      }
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref
          .read(locationNotifierProvider.notifier)
          .fetchAllLocations(isLoadMore: true);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locationState = ref.watch(locationNotifierProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: MediaQuery.of(context).padding.top + 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(IconsaxPlusLinear.arrow_left),
                  onPressed: () {
                    Navigator.of(context).pop();
                    Future.delayed(const Duration(milliseconds: 300), () {
                      ref
                          .read(locationNotifierProvider.notifier)
                          .searchLocations('');
                    });
                  },
                ),
                if (_isSearchVisible)
                  Expanded(
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            IconsaxPlusLinear.search_normal,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              autofocus: true,
                              autocorrect: false,
                              enableSuggestions: false,
                              style: TextStyle(color: colorScheme.onSurface),
                              decoration: InputDecoration(
                                hintText: 'Search by name or postcode...',
                                hintStyle: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                  fontFamily: "Inter",
                                  fontSize: 13,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              onChanged: (val) {
                                setState(() {}); // To show/hide close button
                                ref
                                    .read(locationNotifierProvider.notifier)
                                    .searchLocations(val);
                              },
                            ),
                          ),
                          if (_searchController.text.isNotEmpty)
                            IconButton(
                              icon: Icon(
                                Icons.close,
                                size: 20,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                });
                                ref
                                    .read(locationNotifierProvider.notifier)
                                    .searchLocations('');
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (!_isSearchVisible) const Spacer(),
                IconButton(
                  icon: Icon(
                    _isSearchVisible
                        ? Icons.close
                        : IconsaxPlusLinear.search_normal,
                    color: colorScheme.onSurface,
                  ),
                  onPressed: () {
                    setState(() {
                      _isSearchVisible = !_isSearchVisible;
                      if (!_isSearchVisible) {
                        _searchController.clear();
                        ref
                            .read(locationNotifierProvider.notifier)
                            .searchLocations('');
                      }
                    });
                  },
                ),
              ],
            ),
          ),
          if (!_isSearchVisible)
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 8),
              child: HeaderText("Location", fontSize: 24),
            ),

          locationState.isSearching
              ? Expanded(child: _buildSearchResults(locationState, theme))
              : Expanded(
                child: _buildBody(locationState, theme, _scrollController),
              ),
        ],
      ),
      floatingActionButton:
          widget.isSelectionMode
              ? null
              : FloatingActionButton(
                backgroundColor: colorScheme.primary,
                onPressed: () {
                  // Ensure notifier is in create mode (no editing place)
                  ref.read(locationNotifierProvider.notifier).clearEditMode();
                  Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (_) => const CreateLocationScreen(),
                        ),
                      )
                      .then((_) {
                        // Refresh locations when returning from create page
                        // ref.read(locationNotifierProvider.notifier).fetchAllLocations();
                      });
                },
                child: const Icon(Icons.add, color: Colors.white),
              ),
    );
  }

  Widget _buildBody(
    LocationState locationState,
    ThemeData theme,
    ScrollController scrollController,
  ) {
    if (locationState.locationsStatus.isLoading) {
      return Center(
        child: SpinKitCircle(color: MelColors.primaryColor, size: 50),
      );
    }

    if (locationState.locationsStatus.isError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 48),
            const SizedBox(height: 16),
            Text(
              locationState.failure?.message ?? 'An error occurred',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                ref.read(locationNotifierProvider.notifier).fetchAllLocations();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (locationState.locations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_off,
              color: theme.colorScheme.onSurfaceVariant,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text('No locations found', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              widget.isSelectionMode
                  ? 'Add locations before creating shifts'
                  : 'Tap the + button to add a new location',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator.adaptive(
      onRefresh: () async {
        await ref.read(locationNotifierProvider.notifier).fetchAllLocations();
      },
      child: ListView.builder(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        itemCount: locationState.locations.length,
        itemBuilder: (context, index) {
          final location = locationState.locations[index];
          return PlaceCard(
            place: location,
            onTap:
                widget.onLocationSelected ??
                (widget.isSelectionMode
                    ? null
                    : (place) => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LocationDetailPage(place: place),
                      ),
                    )),
          );
        },
      ),
    );
  }

  Widget _buildSearchResults(LocationState locationState, ThemeData theme) {
    if (locationState.searchStatus.isLoading) {
      return Center(
        child: SpinKitThreeBounce(color: MelColors.primaryColor, size: 20),
      );
    }

    if (locationState.searchStatus.isError) {
      return Center(
        child: Text(
          'Error searching locations',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      );
    }

    if (locationState.searchedLocations.isEmpty &&
        locationState.searchStatus.isSuccess) {
      return Center(
        child: Text(
          'No locations found for your search',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      itemCount: locationState.searchedLocations.length,
      itemBuilder: (context, index) {
        final location = locationState.searchedLocations[index];
        return PlaceCard(
          place: location,
          onTap:
              widget.onLocationSelected ??
              (widget.isSelectionMode
                  ? null
                  : (place) => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LocationDetailPage(place: place),
                    ),
                  )),
        );
      },
    );
  }
}

class PlaceCard extends StatelessWidget {
  final PlaceModel place;
  final Function(PlaceModel)? onTap;

  const PlaceCard({super.key, required this.place, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cardContent = Container(
      height: 80,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MelColors.text1Color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: Color(0xffE3FCFE),
              shape: BoxShape.circle,
            ),
            child: Icon(
              IconsaxPlusLinear.location,
              size: 24,
              color: MelColors.primaryColor,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BodyText(
                  place.placeName ?? 'Unknown Location',
                  color: MelColors.text2Color,
                ),

                const SizedBox(height: 4),

                // Content Section
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        IconsaxPlusLinear.sms,
                        size: 16,
                        color: MelColors.text1Color,
                      ),
                      const SizedBox(width: 4),
                      BodyText(
                        place.postcode ?? 'N/A',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        IconsaxPlusLinear.building,
                        size: 16,
                        color: MelColors.text1Color,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: BodyText(
                          place.company ?? 'N/A',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (onTap != null) {
      return GestureDetector(onTap: () => onTap!(place), child: cardContent);
    }

    return cardContent;
  }
}
