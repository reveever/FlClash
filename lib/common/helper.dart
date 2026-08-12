const defaultHelperPort = 47898;
const minHelperPort = 1024;
const maxHelperPort = 49151;

bool isValidHelperPort(int port) {
  return port >= minHelperPort && port <= maxHelperPort;
}

bool isHelperPortConflict(int port, Iterable<int> proxyPorts) {
  return proxyPorts.where((proxyPort) => proxyPort != 0).contains(port);
}
