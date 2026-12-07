/// Where the owner is tax resident. Not a territory and not a zone: the
/// régimen común is one territory spanning two zones (Canarias runs an hour
/// behind). Stored by its [name].
enum Residence { bizkaia, gipuzkoa, alava, navarra, comun, canarias }

/// Spanish IRPF territories only (foral and común), not a multi-country
/// abstraction.
enum Territory { bizkaia, gipuzkoa, alava, navarra, comun }

/// The territory whose rules apply, and the zone its calendar is read in.
final class Jurisdiction {
  const Jurisdiction({required this.territory, required this.zone});

  final Territory territory;
  final String zone;
}

Jurisdiction jurisdictionOf(Residence residence) => switch (residence) {
      Residence.bizkaia => const Jurisdiction(
          territory: Territory.bizkaia,
          zone: 'Europe/Madrid',
        ),
      Residence.gipuzkoa => const Jurisdiction(
          territory: Territory.gipuzkoa,
          zone: 'Europe/Madrid',
        ),
      Residence.alava => const Jurisdiction(
          territory: Territory.alava,
          zone: 'Europe/Madrid',
        ),
      Residence.navarra => const Jurisdiction(
          territory: Territory.navarra,
          zone: 'Europe/Madrid',
        ),
      Residence.comun => const Jurisdiction(
          territory: Territory.comun,
          zone: 'Europe/Madrid',
        ),
      Residence.canarias => const Jurisdiction(
          territory: Territory.comun,
          zone: 'Atlantic/Canary',
        ),
    };
