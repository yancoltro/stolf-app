/// Velocidade ao soltar um arraste, só quando ela concorda com o último
/// movimento do dedo.
///
/// O Flutter estima a velocidade pelas últimas posições. Em um aparelho lento
/// elas chegam em intervalos irregulares, e a estimativa pode sair com o
/// sentido trocado, como se o dedo tivesse voltado.
double trustedVelocity({required double estimated, required double lastMove}) =>
    estimated * lastMove > 0 ? estimated : 0;
