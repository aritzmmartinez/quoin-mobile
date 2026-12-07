import 'package:quoin_core/quoin_core.dart';

import 'package:quoin/src/core/l10n/gen/app_localizations.dart';

String taxResidenceName(AppLocalizations l10n, Residence residence) =>
    switch (residence) {
      Residence.bizkaia => l10n.taxResidenceBizkaia,
      Residence.gipuzkoa => l10n.taxResidenceGipuzkoa,
      Residence.alava => l10n.taxResidenceAlava,
      Residence.navarra => l10n.taxResidenceNavarra,
      Residence.comun => l10n.taxResidenceComun,
      Residence.canarias => l10n.taxResidenceCanarias,
    };

String taxTerritoryName(AppLocalizations l10n, Territory territory) =>
    switch (territory) {
      Territory.bizkaia => l10n.taxResidenceBizkaia,
      Territory.gipuzkoa => l10n.taxResidenceGipuzkoa,
      Territory.alava => l10n.taxResidenceAlava,
      Territory.navarra => l10n.taxResidenceNavarra,
      Territory.comun => l10n.taxResidenceComun,
    };

/// Whether the two savings pools offset each other at all.
bool poolsCross(Territory territory) =>
    territoryRules(territory).crossOffsetLimit != '0';

String taxHowIntro(AppLocalizations l10n, Territory territory) =>
    switch (territory) {
      Territory.bizkaia => l10n.taxHowIntro,
      Territory.gipuzkoa => l10n.taxHowIntroGipuzkoa,
      Territory.alava => l10n.taxHowIntroAlava,
      Territory.navarra => l10n.taxHowIntroNavarra,
      Territory.comun => l10n.taxHowIntroComun,
    };

String taxHowRules(AppLocalizations l10n, Territory territory) =>
    switch (territory) {
      Territory.bizkaia => l10n.taxHowRules,
      Territory.gipuzkoa => l10n.taxHowRulesGipuzkoa,
      Territory.alava => l10n.taxHowRulesAlava,
      Territory.navarra => l10n.taxHowRulesNavarra,
      Territory.comun => l10n.taxHowRulesComun,
    };

String taxHowSwapSource(AppLocalizations l10n, Territory territory) =>
    switch (territory) {
      Territory.bizkaia || Territory.alava => l10n.taxHowSwapSource,
      Territory.gipuzkoa => l10n.taxHowSwapSourceGipuzkoa,
      Territory.navarra => l10n.taxHowSwapSourceNavarra,
      Territory.comun => l10n.taxHowSwapSourceComun,
    };

/// Bizkaia, Gipuzkoa and Álava defer crypto losses; Navarra and común do
/// not, and say so in the same paragraph.
String taxHowWashBody(AppLocalizations l10n, Territory territory) =>
    switch (territory) {
      Territory.bizkaia ||
      Territory.gipuzkoa ||
      Territory.alava => l10n.taxHowWashBody,
      Territory.navarra || Territory.comun => l10n.taxHowWashBodyComun,
    };
