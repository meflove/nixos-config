{angl, ...}: {
  # INFO:
  # Bridge between den entities and the local `angl` aspect registry:
  # a host resolves to angl.hosts.<name>, a user to angl.users.<name>.
  den.schema = {
    host = {host, ...}: {
      aspect = angl.hosts.${host.hostName};
    };

    user = {user, ...}: {
      aspect = angl.users.${user.userName};
    };

    home = {home, ...}: {
      aspect = angl.homes.${home.name};
    };
  };
}
