enum SpaceRole { owner, editor, viewer }

enum Visibility { shared, private }

final class LocalUser {
  const LocalUser({required this.id, required this.displayName});
  final String id;
  final String displayName;
}

final class Space {
  const Space({
    required this.id,
    required this.name,
    required this.currency,
    this.isHidden = false,
  });
  final String id;
  final String name;
  final String currency;
  final bool isHidden;
}

final class LocalContext {
  const LocalContext({
    required this.user,
    required this.space,
    required this.role,
  });
  final LocalUser user;
  final Space space;
  final SpaceRole role;
}
