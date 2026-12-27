/// Light level classification for a plant space / microclimate.
enum LightLevel {
  low('Low Light'),
  mediumIndirect('Medium Indirect'),
  brightIndirect('Bright Indirect'),
  partialDirect('Partial Direct');

  const LightLevel(this.displayName);
  final String displayName;
}

/// Container / pot material used by a potted houseplant.
enum PotMaterial {
  terracotta('Terracotta'),
  plastic('Plastic'),
  ceramic('Ceramic'),
  selfWatering('Self-Watering'),
  nursery('Nursery'),
  glass('Glass');

  const PotMaterial(this.displayName);
  final String displayName;
}

/// Preferred watering method for a plant.
enum WateringMethod {
  topWater('Top Water'),
  bottomWater('Bottom Water'),
  mistOnly('Mist Only');

  const WateringMethod(this.displayName);
  final String displayName;
}

/// Current health / attention status of a plant.
enum PlantStatus {
  thriving('Thriving'),
  thirsty('Thirsty'),
  needsAttention('Needs Attention'),
  quarantined('Quarantined'),
  dormant('Dormant');

  const PlantStatus(this.displayName);
  final String displayName;
}

/// Care cycle task categories tracked per plant.
enum CareTaskType {
  water('Water'),
  fertilize('Fertilize'),
  rotate('Rotate Pot'),
  mist('Mist'),
  wipeLeaves('Wipe Leaves'),
  repot('Repot'),
  treatment('Treatment');

  const CareTaskType(this.displayName);
  final String displayName;
}

/// Outcome recorded in `care_logs`.
enum CareLogAction {
  completed('Completed'),
  stillDampSnoozed('Still Damp'),
  snoozed('Snoozed'),
  skipped('Skipped');

  const CareLogAction(this.displayName);
  final String displayName;
}

/// Medium used for propagating a cutting.
enum PropagationMedium {
  water('Water'),
  sphagnumMoss('Sphagnum Moss'),
  perlite('Perlite'),
  cocoPeat('Coco Peat'),
  soil('Soil');

  const PropagationMedium(this.displayName);
  final String displayName;
}

/// Lifecycle stage of a propagation cutting.
enum PropagationStage {
  cutting('Cutting'),
  rooting('Rooting'),
  rooted('Rooted'),
  potted('Potted');

  const PropagationStage(this.displayName);
  final String displayName;
}

/// Lifecycle status of a logged plant health diagnosis.
enum HealthDiagnosisStatus {
  active('Active'),
  monitoring('Monitoring'),
  recovered('Recovered');

  const HealthDiagnosisStatus(this.displayName);
  final String displayName;
}

/// Granular toxicity classification for cats, dogs, or humans.
enum ToxicityLevel {
  safe('Safe'),
  mildIrritant('Mild Irritant'),
  toxic('Toxic');

  const ToxicityLevel(this.displayName);
  final String displayName;
}

/// Overall indoor care difficulty rating in the Plant Encyclopedia.
enum PlantDifficulty {
  easy('Easy'),
  moderate('Moderate'),
  expert('Expert');

  const PlantDifficulty(this.displayName);
  final String displayName;
}

/// Typical indoor growth pace of a houseplant species.
enum GrowthRate {
  slow('Slow'),
  moderate('Moderate'),
  fast('Fast');

  const GrowthRate(this.displayName);
  final String displayName;
}

/// Priority level for a desired plant in the Wishlist (stored as int 1..3).
enum WishlistPriority {
  low(1, 'Someday'),
  medium(2, 'Soon'),
  high(3, 'Must-Have');

  const WishlistPriority(this.value, this.displayName);
  final int value;
  final String displayName;

  static WishlistPriority fromValue(int value) {
    return switch (value) {
      <= 1 => WishlistPriority.low,
      2 => WishlistPriority.medium,
      _ => WishlistPriority.high,
    };
  }
}
