import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const JogoDaVelhaApp());
}

enum DificuldadeIA {
  facil('Fácil'),
  medio('Médio'),
  dificil('Difícil');

  final String rotulo;
  const DificuldadeIA(this.rotulo);
}

class JogoDaVelhaApp extends StatelessWidget {
  const JogoDaVelhaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jogo da Velha',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const TelaJogo(),
    );
  }
}

class TelaJogo extends StatefulWidget {
  const TelaJogo({super.key});

  @override
  State<TelaJogo> createState() => _TelaJogoState();
}

class _TelaJogoState extends State<TelaJogo> {
  static const List<int> _tamanhosDisponiveis = [3, 6, 9, 12];
  static const int _tamanhoVitoria = 3;
  final Random _random = Random();

  int _tamanhoGrade = 3;
  late List<String> _tabuleiro;
  int? _ultimaJogada;

  // Controle de turnos, modo e dificuldade
  bool _isPvP = true; // true = 2 Jogadores | false = Jogador vs Máquina
  DificuldadeIA _dificuldade = DificuldadeIA.medio;
  String _jogadorAtual = 'X';
  bool _jogoFinalizado = false;
  String _mensagemStatus = '';
  List<int> _linhaVencedora = [];

  // Nomes dos jogadores
  String _nomeJogador1 = 'Jogador 1';
  String _nomeJogador2 = 'Jogador 2';

  // Placar
  int _placarX = 0;
  int _placarO = 0;
  int _empates = 0;

  String get _nomeOAtual =>
      _isPvP ? _nomeJogador2 : 'Máquina (${_dificuldade.rotulo})';

  @override
  void initState() {
    super.initState();
    _tabuleiro = List.filled(_tamanhoGrade * _tamanhoGrade, '');
    _atualizarMensagemTurno();
  }

  void _atualizarMensagemTurno() {
    if (_jogoFinalizado) return;
    final nomeAtual = _jogadorAtual == 'X' ? _nomeJogador1 : _nomeOAtual;
    _mensagemStatus = 'Vez de: $nomeAtual ($_jogadorAtual)';
  }

  // Alterna entre PvP e PvE (Máquina)
  void _alterarModoJogo(bool pvp) {
    if (_isPvP == pvp) return;
    setState(() {
      _isPvP = pvp;
      _zerarPlacar();
    });
  }

  // Altera a dificuldade da IA
  void _alterarDificuldade(DificuldadeIA novaDificuldade) {
    if (_dificuldade == novaDificuldade) return;
    setState(() {
      _dificuldade = novaDificuldade;
      _atualizarMensagemTurno();
    });
  }

  // Altera o tamanho da grade (3x3, 6x6, 9x9, 12x12)
  void _alterarTamanhoGrade(int novoTamanho) {
    if (_tamanhoGrade == novoTamanho) return;
    setState(() {
      _tamanhoGrade = novoTamanho;
      _zerarPlacar();
    });
  }

  // Reinicia apenas o tabuleiro (mantém o placar)
  void _recomecarJogo() {
    setState(() {
      _tabuleiro = List.filled(_tamanhoGrade * _tamanhoGrade, '');
      _ultimaJogada = null;
      _jogadorAtual = 'X';
      _jogoFinalizado = false;
      _linhaVencedora = [];
      _atualizarMensagemTurno();
    });
  }

  // Zera o placar e reinicia o tabuleiro
  void _zerarPlacar() {
    setState(() {
      _placarX = 0;
      _placarO = 0;
      _empates = 0;
      _recomecarJogo();
    });
  }

  // Lógica ao clicar em uma célula
  void _fazerJogada(int index) {
    if (_tabuleiro[index] != '' || _jogoFinalizado) return;

    // Impede clique humano durante o turno da máquina
    if (!_isPvP && _jogadorAtual == 'O') return;

    setState(() {
      _tabuleiro[index] = _jogadorAtual;
      _ultimaJogada = index;
      _verificarVencedor();

      if (!_jogoFinalizado) {
        _jogadorAtual = _jogadorAtual == 'X' ? 'O' : 'X';
        _atualizarMensagemTurno();

        // Se for contra a máquina e for a vez do 'O'
        if (!_isPvP && _jogadorAtual == 'O') {
          Future.delayed(const Duration(milliseconds: 300), () {
            if (mounted && !_jogoFinalizado) {
              _jogadaMaquina();
            }
          });
        }
      }
    });
  }

  // Inteligência Artificial da Máquina com objetivo de alinhar 3 peças
  void _jogadaMaquina() {
    final totalCelulas = _tamanhoGrade * _tamanhoGrade;
    final vazias = <int>[];
    for (int i = 0; i < totalCelulas; i++) {
      if (_tabuleiro[i] == '') vazias.add(i);
    }
    if (vazias.isEmpty) return;

    int? melhorJogada;

    switch (_dificuldade) {
      case DificuldadeIA.facil:
        melhorJogada = vazias[_random.nextInt(vazias.length)];
        break;

      case DificuldadeIA.medio:
        // 75% de chance de checar vitória imediata ou bloqueio de 3 em linha
        if (_random.nextDouble() < 0.75) {
          melhorJogada = _encontrarJogadaCritica('O', _tamanhoVitoria);
          melhorJogada ??= _encontrarJogadaCritica('X', _tamanhoVitoria);
        }
        melhorJogada ??= vazias[_random.nextInt(vazias.length)];
        break;

      case DificuldadeIA.dificil:
        melhorJogada = _encontrarJogadaCritica('O', _tamanhoVitoria); // Tenta fechar 3
        melhorJogada ??= _encontrarJogadaCritica('X', _tamanhoVitoria); // Bloqueia 3 do oponente
        melhorJogada ??= _encontrarJogadaCritica('O', 2); // Cria dupla promissora
        melhorJogada ??= _encontrarJogadaCritica('X', 2); // Contém dupla do oponente

        if (melhorJogada == null) {
          final centro =
              ((_tamanhoGrade ~/ 2) * _tamanhoGrade) + (_tamanhoGrade ~/ 2);
          if (_tabuleiro[centro] == '') {
            melhorJogada = centro;
          }
        }

        if (melhorJogada == null) {
          final adjacentes = _candidatasAdjacentes();
          if (adjacentes.isNotEmpty) {
            melhorJogada = adjacentes[_random.nextInt(adjacentes.length)];
          }
        }

        melhorJogada ??= vazias[_random.nextInt(vazias.length)];
        break;
    }

    setState(() {
      _tabuleiro[melhorJogada!] = 'O';
      _ultimaJogada = melhorJogada;
      _verificarVencedor();
      if (!_jogoFinalizado) {
        _jogadorAtual = 'X';
        _atualizarMensagemTurno();
      }
    });
  }

  // Retorna células vazias vizinhas a alguma peça existente
  List<int> _candidatasAdjacentes() {
    final candidatos = <int>{};
    for (int i = 0; i < _tabuleiro.length; i++) {
      if (_tabuleiro[i].isEmpty) continue;
      final linha = i ~/ _tamanhoGrade;
      final coluna = i % _tamanhoGrade;

      for (int dl = -1; dl <= 1; dl++) {
        for (int dc = -1; dc <= 1; dc++) {
          if (dl == 0 && dc == 0) continue;
          final nl = linha + dl;
          final nc = coluna + dc;
          if (nl >= 0 && nl < _tamanhoGrade && nc >= 0 && nc < _tamanhoGrade) {
            final idx = nl * _tamanhoGrade + nc;
            if (_tabuleiro[idx].isEmpty) {
              candidatos.add(idx);
            }
          }
        }
      }
    }
    return candidatos.toList();
  }

  // Procura uma janela de tamanho `alvo` com (`alvo - 1`) peças iguais e 1 espaço vazio
  int? _encontrarJogadaCritica(String simbolo, int alvo) {
    if (alvo < 2) return null;

    const direcoes = [
      [0, 1],  // Horizontal
      [1, 0],  // Vertical
      [1, 1],  // Diagonal principal
      [1, -1], // Diagonal secundária
    ];

    for (int linha = 0; linha < _tamanhoGrade; linha++) {
      for (int coluna = 0; coluna < _tamanhoGrade; coluna++) {
        for (final dir in direcoes) {
          final dl = dir[0];
          final dc = dir[1];
          final fimLinha = linha + dl * (alvo - 1);
          final fimColuna = coluna + dc * (alvo - 1);

          if (fimLinha < 0 ||
              fimLinha >= _tamanhoGrade ||
              fimColuna < 0 ||
              fimColuna >= _tamanhoGrade) {
            continue;
          }

          int countSimbolo = 0;
          int countVazio = 0;
          int? indexVazio;

          for (int passo = 0; passo < alvo; passo++) {
            final r = linha + dl * passo;
            final c = coluna + dc * passo;
            final idx = r * _tamanhoGrade + c;
            final valor = _tabuleiro[idx];

            if (valor == simbolo) {
              countSimbolo++;
            } else if (valor == '') {
              countVazio++;
              indexVazio = idx;
            }
          }

          if (countSimbolo == alvo - 1 && countVazio == 1 && indexVazio != null) {
            return indexVazio;
          }
        }
      }
    }
    return null;
  }

  // Verifica vitória (3 peças alinhadas) ou empate
  void _verificarVencedor() {
    const direcoes = [
      [0, 1],  // Horizontal
      [1, 0],  // Vertical
      [1, 1],  // Diagonal principal
      [1, -1], // Diagonal secundária
    ];

    for (int linha = 0; linha < _tamanhoGrade; linha++) {
      for (int coluna = 0; coluna < _tamanhoGrade; coluna++) {
        final idxInicial = linha * _tamanhoGrade + coluna;
        final primeiro = _tabuleiro[idxInicial];
        if (primeiro == '') continue;

        for (final dir in direcoes) {
          final dl = dir[0];
          final dc = dir[1];
          final fimLinha = linha + dl * (_tamanhoVitoria - 1);
          final fimColuna = coluna + dc * (_tamanhoVitoria - 1);

          if (fimLinha < 0 ||
              fimLinha >= _tamanhoGrade ||
              fimColuna < 0 ||
              fimColuna >= _tamanhoGrade) {
            continue;
          }

          final sequencia = <int>[idxInicial];
          bool todosIguais = true;

          for (int passo = 1; passo < _tamanhoVitoria; passo++) {
            final r = linha + dl * passo;
            final c = coluna + dc * passo;
            final idx = r * _tamanhoGrade + c;
            if (_tabuleiro[idx] != primeiro) {
              todosIguais = false;
              break;
            }
            sequencia.add(idx);
          }

          if (todosIguais) {
            _jogoFinalizado = true;
            _linhaVencedora = sequencia;
            if (primeiro == 'X') {
              _placarX++;
              _mensagemStatus = '🎉 $_nomeJogador1 venceu!';
            } else {
              _placarO++;
              _mensagemStatus = '🎉 $_nomeOAtual venceu!';
            }
            return;
          }
        }
      }
    }

    // Verifica empate
    if (!_tabuleiro.contains('')) {
      _jogoFinalizado = true;
      _empates++;
      _mensagemStatus = '🤝 Empate (Deu Velha)!';
    }
  }

  double _espessuraTracoSimbolo() {
    switch (_tamanhoGrade) {
      case 3:
        return 7.5;
      case 6:
        return 4.5;
      case 9:
        return 3.0;
      case 12:
      default:
        return 2.2;
    }
  }

  // Modal para editar os nomes conforme o modo de jogo
  void _abrirDialogoNomes() {
    final controllerP1 = TextEditingController(text: _nomeJogador1);
    final controllerP2 = TextEditingController(text: _nomeJogador2);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Alterar Nomes'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controllerP1,
                decoration: const InputDecoration(
                  labelText: 'Nome do Jogador 1 (X)',
                  border: OutlineInputBorder(),
                ),
                maxLength: 15,
              ),
              if (_isPvP) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: controllerP2,
                  decoration: const InputDecoration(
                    labelText: 'Nome do Jogador 2 (O)',
                    border: OutlineInputBorder(),
                  ),
                  maxLength: 15,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                setState(() {
                  _nomeJogador1 = controllerP1.text.trim().isEmpty
                      ? 'Jogador 1'
                      : controllerP1.text.trim();
                  if (_isPvP) {
                    _nomeJogador2 = controllerP2.text.trim().isEmpty
                        ? 'Jogador 2'
                        : controllerP2.text.trim();
                  }
                  _atualizarMensagemTurno();
                });
                Navigator.pop(context);
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final espacamento = _tamanhoGrade <= 6 ? 8.0 : 4.0;
    final bordaCelula = _tamanhoGrade <= 6 ? 2.5 : 1.5;
    final raioCelula = _tamanhoGrade <= 6 ? 10.0 : 6.0;
    final corStatus = _jogoFinalizado
        ? (_linhaVencedora.isNotEmpty ? Colors.green.shade800 : Colors.amber.shade900)
        : (_jogadorAtual == 'X' ? Colors.indigo.shade800 : Colors.deepOrange.shade800);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.grid_3x3_rounded),
            SizedBox(width: 8),
            Text(
              'Jogo da Velha',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Alterar nomes',
            onPressed: _abrirDialogoNomes,
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.indigo.shade50.withValues(alpha: 0.65),
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // 1. Seletor de Modo de Jogo
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('2 Jogadores'),
                      icon: Icon(Icons.people),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('vs Máquina'),
                      icon: Icon(Icons.smart_toy),
                    ),
                  ],
                  selected: {_isPvP},
                  onSelectionChanged: (Set<bool> newSelection) {
                    _alterarModoJogo(newSelection.first);
                  },
                ),
                const SizedBox(height: 10),

                // 2. Seletor de Dificuldade (apenas vs Máquina)
                if (!_isPvP) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: DificuldadeIA.values.map((nivel) {
                      final selecionado = _dificuldade == nivel;
                      return ChoiceChip(
                        avatar: Icon(
                          nivel == DificuldadeIA.facil
                              ? Icons.sentiment_satisfied
                              : nivel == DificuldadeIA.medio
                                  ? Icons.psychology
                                  : Icons.local_fire_department,
                          size: 18,
                        ),
                        label: Text(nivel.rotulo),
                        selected: selecionado,
                        onSelected: (_) => _alterarDificuldade(nivel),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                ],

                // 3. Seletor de Tamanho da Grade (3x3, 6x6, 9x9, 12x12)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: _tamanhosDisponiveis.map((tamanho) {
                    final selecionado = _tamanhoGrade == tamanho;
                    return ChoiceChip(
                      label: Text('${tamanho}x$tamanho'),
                      selected: selecionado,
                      onSelected: (_) => _alterarTamanhoGrade(tamanho),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // 4. Placar com indicador visual de turno ativo
                Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _construirItemPlacar(
                          '$_nomeJogador1 (X)',
                          _placarX,
                          Colors.indigo,
                          ativo: !_jogoFinalizado && _jogadorAtual == 'X',
                        ),
                        _construirItemPlacar(
                          'Empates',
                          _empates,
                          Colors.grey.shade700,
                          ativo: false,
                        ),
                        _construirItemPlacar(
                          _nomeOAtual,
                          _placarO,
                          Colors.deepOrange,
                          ativo: !_jogoFinalizado && _jogadorAtual == 'O',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 5. Banner de Status e Meta de 3 em Linha
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  decoration: BoxDecoration(
                    color: corStatus.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: corStatus.withValues(alpha: 0.45)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _jogoFinalizado
                                ? (_linhaVencedora.isNotEmpty
                                    ? Icons.emoji_events
                                    : Icons.handshake)
                                : (!_isPvP && _jogadorAtual == 'O'
                                    ? Icons.smart_toy
                                    : Icons.play_circle_fill),
                            color: corStatus,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _mensagemStatus,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: corStatus,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Grade ${_tamanhoGrade}x$_tamanhoGrade • Alinhe $_tamanhoVitoria para vencer',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 6. Tabuleiro Dinâmico com Peças Desenhadas
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        padding: EdgeInsets.all(_tamanhoGrade <= 6 ? 8 : 5),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.indigo.shade100,
                              Colors.indigo.shade50,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.indigo.shade900,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.indigo.shade900.withValues(alpha: 0.14),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: _tamanhoGrade,
                            crossAxisSpacing: espacamento,
                            mainAxisSpacing: espacamento,
                          ),
                          itemCount: _tamanhoGrade * _tamanhoGrade,
                          itemBuilder: (context, index) {
                            final isVencedor = _linhaVencedora.contains(index);
                            final isUltima = _ultimaJogada == index && !isVencedor;
                            final valor = _tabuleiro[index];

                            return GestureDetector(
                              onTap: () => _fazerJogada(index),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                decoration: BoxDecoration(
                                  color: isVencedor
                                      ? Colors.green.shade100
                                      : (isUltima
                                          ? Colors.amber.shade50
                                          : Colors.white),
                                  borderRadius: BorderRadius.circular(raioCelula),
                                  border: Border.all(
                                    color: isVencedor
                                        ? Colors.green.shade700
                                        : (isUltima
                                            ? Colors.amber.shade700
                                            : Colors.indigo.shade900),
                                    width: isVencedor ? bordaCelula + 0.8 : bordaCelula,
                                  ),
                                  boxShadow: isVencedor
                                      ? [
                                          BoxShadow(
                                            color: Colors.green.withValues(alpha: 0.35),
                                            blurRadius: 8,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Stack(
                                  children: [
                                    if (isUltima)
                                      Positioned(
                                        top: 3,
                                        right: 3,
                                        child: Container(
                                          width: _tamanhoGrade <= 6 ? 7 : 5,
                                          height: _tamanhoGrade <= 6 ? 7 : 5,
                                          decoration: BoxDecoration(
                                            color: Colors.amber.shade700,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    Padding(
                                      padding: EdgeInsets.all(
                                        _tamanhoGrade <= 6 ? 10 : 5,
                                      ),
                                      child: Center(
                                        child: _construirSimbolo(valor, isVencedor),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 7. Botões de Controle
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _zerarPlacar,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Zerar Placar'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _recomecarJogo,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Recomeçar'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _construirSimbolo(String valor, bool isVencedor) {
    if (valor.isEmpty) return const SizedBox.shrink();

    final espessura = _espessuraTracoSimbolo();
    if (valor == 'X') {
      return CustomPaint(
        size: const Size.square(120),
        painter: _SimboloXPainter(
          corPrimaria: isVencedor ? Colors.green.shade700 : Colors.indigo.shade600,
          corSecundaria: isVencedor ? Colors.green.shade400 : Colors.blue.shade400,
          espessura: espessura,
        ),
      );
    }

    return CustomPaint(
      size: const Size.square(120),
      painter: _SimboloOPainter(
        corPrimaria: isVencedor ? Colors.green.shade700 : Colors.deepOrange.shade600,
        corSecundaria: isVencedor ? Colors.green.shade400 : Colors.amber.shade600,
        espessura: espessura,
      ),
    );
  }

  Widget _construirItemPlacar(
    String titulo,
    int pontos,
    Color cor, {
    required bool ativo,
  }) {
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: ativo ? cor.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: ativo ? cor : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: cor,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              pontos.toString(),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SimboloXPainter extends CustomPainter {
  final Color corPrimaria;
  final Color corSecundaria;
  final double espessura;

  _SimboloXPainter({
    required this.corPrimaria,
    required this.corSecundaria,
    required this.espessura,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [corPrimaria, corSecundaria],
      ).createShader(Offset.zero & size)
      ..strokeWidth = espessura
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset.zero, Offset(size.width, size.height), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant _SimboloXPainter oldDelegate) {
    return oldDelegate.corPrimaria != corPrimaria ||
        oldDelegate.corSecundaria != corSecundaria ||
        oldDelegate.espessura != espessura;
  }
}

class _SimboloOPainter extends CustomPainter {
  final Color corPrimaria;
  final Color corSecundaria;
  final double espessura;

  _SimboloOPainter({
    required this.corPrimaria,
    required this.corSecundaria,
    required this.espessura,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final raio = (min(size.width, size.height) - espessura) / 2;

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [corPrimaria, corSecundaria],
      ).createShader(Offset.zero & size)
      ..strokeWidth = espessura
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, raio, paint);
  }

  @override
  bool shouldRepaint(covariant _SimboloOPainter oldDelegate) {
    return oldDelegate.corPrimaria != corPrimaria ||
        oldDelegate.corSecundaria != corSecundaria ||
        oldDelegate.espessura != espessura;
  }
}