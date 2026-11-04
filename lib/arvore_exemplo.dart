// ============================================================================
// FLUTTER & DART - COMENTÁRIOS EXPLICATIVOS
// ============================================================================

// IMPORT (Importação de Pacotes)
// ============================================================================
// Importa o pacote 'material.dart' do Flutter
// Material Design é um sistema de design criado pelo Google
// Fornece componentes visuais prontos como Scaffold, AppBar, Button, etc.
// Em Dart, 'package:' é um prefixo que indica dependências externas
import 'package:flutter/material.dart';

// ============================================================================
// CLASSE PRINCIPAL - ArvoreExemplo
// ============================================================================
//
// Uma CLASSE é um modelo/blueprint que define como um objeto deve se comportar
// Esta classe cria um Widget (componente visual) do Flutter
//
// [StatelessWidget] significa que este widget é IMUTÁVEL:
// - Seus dados NÃO mudam após a criação
// - Se precisa mudar dados, use StatefulWidget em vez disso
// - StatelessWidget é mais eficiente porque o Flutter sabe que nunca muda
//
// [extends] significa HERANÇA - ArvoreExemplo herda comportamentos de StatelessWidget
// Assim, herda automaticamente o método build() que precisa implementar
class ArvoreExemplo extends StatelessWidget {
  // ============================================================================
  // CONSTRUTOR DA CLASSE
  // ============================================================================
  //
  // Um CONSTRUTOR é um método especial que cria uma instância (objeto) da classe
  //
  // [const] em Dart significa que este objeto é IMUTÁVEL e pode ser compilado
  // em TEMPO DE COMPILAÇÃO (compile-time), não em tempo de execução
  // - Melhora PERFORMANCE
  // - O Dart pode reutilizar instâncias const
  //
  // [{super.key}] é um parâmetro NOMEADO e OPCIONAL (entre chaves)
  // - [super.key]: "super" passa a chave para a classe pai (StatelessWidget)
  // - [key] em Flutter é um identificador único para widgets
  // - Usado pelo Flutter para rastrear e recuperar widgets quando a árvore muda
  // - Ex: se você tem uma Lista de widgets, a key ajuda Flutter a saber qual é qual
  const ArvoreExemplo({super.key});

  // ============================================================================
  // MÉTODO BUILD() - CONSTRUINDO A INTERFACE VISUAL
  // ============================================================================
  //
  // [build()] é um MÉTODO OBRIGATÓRIO que todo StatelessWidget DEVE ter
  // Este método retorna um Widget que descreve o que mostrar na tela
  //
  // [@override] significa "estou sobrescrevendo um método da classe pai"
  // O Flutter chama build() automaticamente quando precisa renderizar
  //
  // [BuildContext context] é um parâmetro que fornece:
  // - Informações sobre aonde este widget está na ÁRVORE DE WIDGETS
  // - Acesso a dados como tema, tamanho da tela, etc.
  // - Necessário para muitas operações do Flutter (navigation, etc.)
  //
  // [Widget] é o TIPO DE RETORNO - este método retorna um Widget
  // Um Widget é qualquer coisa visual no Flutter (botão, texto, caixa, etc.)
  @override
  Widget build(BuildContext context) {
    // ========================================================================
    // SCAFFOLD - ESTRUTURA PRINCIPAL (Material Design)
    // ========================================================================
    //
    // Scaffold é como o "esqueleto" de uma tela no Material Design
    // Fornece estrutura padrão com:
    // - AppBar (barra no topo)
    // - Body (conteúdo principal)
    // - FloatingActionButton (botão flutuante)
    // - Drawer (menu lateral)
    // - BottomNavigationBar (barra de navegação)
    //
    // Neste caso, usamos apenas a propriedade 'body'
    return Scaffold(
      // ====================================================================
      // BODY - CONTEÚDO PRINCIPAL DA TELA
      // ====================================================================
      // 'body' é uma PROPRIEDADE do Scaffold que define o que vai no centro
      body: Container(
        // ==================================================================
        // CONTAINER - WIDGET DE LAYOUT CUSTOMIZÁVEL
        // ==================================================================
        //
        // Container é como uma "caixa" que você pode estilizar
        // Pode ter:
        // - cor de fundo (color)
        // - padding (espaço interno)
        // - margin (espaço externo)
        // - largura e altura (width, height)
        // - borda (decoration)
        // - sombra (shadow)
        // - e mais...
        //
        // Um Container SEMPRE precisa de um 'child' (filho)
        // Se não tiver child, ele toma toda a tela

        // Propriedade: COR DE FUNDO
        // Este Container terá um fundo verde escuro
        color: const Color.fromARGB(255, 0, 112, 26),
        //
        // [const] aqui significa que a cor é compilada em tempo de compilação
        // [Color.fromARGB()] cria uma cor usando valores ARGB:
        // - A (Alpha/Alfa): 255 = totalmente OPACO (0 seria transparente)
        // - R (Red/Vermelho): 0 = nenhum vermelho
        // - G (Green/Verde): 112 = quantidade de verde
        // - B (Blue/Azul): 26 = pequena quantidade de azul
        // Resultado: Uma cor VERDE ESCURA

        // Propriedade: CHILD (FILHO)
        // ================================================================
        //
        // [child] é uma PROPRIEDADE especial de muitos widgets do Flutter
        // Widgets que têm 'child' podem conter UM ÚNICO widget filho
        // (Se quiser múltiplos filhos, use 'children' em vez disso)
        //
        // A ÁRVORE DE WIDGETS funciona assim:
        // - Cada widget pode ter um widget filho
        // - O filho é renderizado DENTRO do widget pai
        // - Forma uma estrutura de árvore (como uma árvore genealógica)
        // - O pai controla como o filho é exibido (tamanho, posição, etc.)
        //
        // Neste caso: Container (pai) -> Center (filho)
        // O Center será exibido dentro do Container
        child: const Center(
          // ==============================================================
          // CENTER - WIDGET QUE CENTRALIZA SEU FILHO
          // ==============================================================
          //
          // Center é um widget que centraliza seu filho
          // Centraliza TANTO HORIZONTALMENTE quanto VERTICALMENTE
          //
          // [const] aqui significa que este Center é compilado em compilação
          // Como não tem dados mutáveis, pode ser const
          //
          // Center também precisa de um 'child' (filho)
          // Neste caso: Center (pai) -> Text (filho)
          child: Text(
            // ============================================================
            // TEXT - WIDGET QUE EXIBE TEXTO
            // ============================================================
            //
            // Text é o widget mais simples do Flutter
            // Ele exibe uma string de texto na tela
            //
            // O PRIMEIRO ARGUMENTO é obrigatório: a string de texto
            'Hello World!',

            // Propriedade: STYLE (ESTILO DO TEXTO)
            // ============================================================
            //
            // [style] é uma PROPRIEDADE que recebe um objeto TextStyle
            // TextStyle é uma CLASSE que define como o texto parece
            // Você pode definir:
            // - color (cor)
            // - fontSize (tamanho)
            // - fontWeight (negrito, normal, etc.)
            // - fontStyle (itálico)
            // - decoration (sublinhar, riscar)
            // - letterSpacing (espaço entre letras)
            // - e muito mais...
            style: TextStyle(
              // Propriedade: COR DO TEXTO
              // Usando Color.fromARGB para definir a cor
              color: Color.fromARGB(255, 251, 252, 251),
              // - A (Alpha): 255 = totalmente opaco
              // - R (Red): 251 = muuuito vermelho (quase máximo: 255)
              // - G (Green): 252 = muuuito verde (quase máximo: 255)
              // - B (Blue): 251 = muuuito azul (quase máximo: 255)
              // Resultado: BRANCO (quase) - quando R, G, B são altos, fica branco

              // Propriedade: TAMANHO DA FONTE
              // [fontSize] define o tamanho em dp (Device-independent Pixels)
              // dp é uma medida que se adapta ao tamanho da tela
              // 30dp é um tamanho GRANDE e bem visível
              // Valores comuns: 12 (pequeno), 16 (padrão), 20 (grande), 30 (muito grande)
              fontSize: 30,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// RESUMO - ÁRVORE DE WIDGETS (HIERARQUIA)
// ============================================================================
//
// A estrutura do código forma uma ÁRVORE:
//
//     Scaffold
//       |
//       └─── body: Container
//             |
//             └─── child: Center
//                    |
//                    └─── child: Text
//
// Como funciona:
// 1. Scaffold é a ESTRUTURA BASE (Material Design)
// 2. Container (filho de Scaffold) tem cor verde
// 3. Center (filho de Container) centraliza seu conteúdo
// 4. Text (filho de Center) exibe "Hello World!" em branco
//
// Cada "parent" (pai) controla como seu "child" (filho) é exibido!
// ============================================================================
