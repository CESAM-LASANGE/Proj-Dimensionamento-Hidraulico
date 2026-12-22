# Testes da fase 10: integração da versão 1.1 do engenheiro (OpenEsg 1.2.0)

> **Situação (22/12/2026):** T10-01 a T10-12 implementados e aprovados. Fases 0 a 9 também passaram na mesma rodada, com os testes adaptados às regras da 1.1 conforme `tests/DECISOES.md`.

**Por que existe.** O engenheiro mandou o instalador "OpenEsg 1.1", feito a partir da 0.2.0-alpha. Enquanto isso, a 0.3.0-alpha.1 tinha recebido a fase 8, onda A, e a fase 9. A 1.2.0 junta as duas linhas:

- onde os dois fizeram a mesma coisa, valem a interface e as regras da 1.1;
- o que só a 0.3.0 tinha continua: atualização automática, lâmina com as duas vazões, PV automático em TL/PI/CP com 2+ entradas, alerta de TL no meio da rede, extensão ao traçar, motivo do bloqueio e aviso acima de DN 300 no TIL de passagem.

Convenções de [PHASE-2-5.md](PHASE-2-5.md): estados `PASS` / `FAIL` / `SKIP`.

Como a 1.1 foi recuperada: o instalador só tinha o executável. O código veio do `OpenEsg.pck`, com os scripts compilados (GDScript em tokens) convertidos de volta para texto. A conversão foi validada assim: o texto recompilado gera exatamente os mesmos tokens do original, nos 33 arquivos. Os comentários do código da 0.2.0 foram recolocados onde o código não mudou; os arquivos novos da 1.1 vieram sem comentários (o `.pck` não os guarda). A fusão foi feita em três vias (base 0.2.0-alpha, a nossa 0.3.0-alpha.1 e a 1.1).

Implementação:

- `tests/test_fase10.gd`: T10-01 a T10-11, em modo headless;
- `tests/run_tests.py`: parte de processo do T10-03 (`--abrir=`) e o T10-12;
- adaptações nas fases 0 a 9: [DECISOES.md](DECISOES.md), seção "Fase 10".

---

### T10-01: identidade e abertura

- `APP_NAME` = "OpenEsg", `VERSAO` = "1.2.0" = `config/version` do `project.godot`.
- Os dados do usuário ficam na pasta `OpenEsg` (`config/custom_user_dir_name`).
- O programa abre com projeto em branco, sem alterações nem resultados. O status diz "Pronto. Projeto em branco…" e o título começa por "OpenEsg - ".

### T10-02: migração dos dados do DimEsgoto

Só roda com dados isolados (`XDG_DATA_HOME` do runner).

- Arquivos e `logs/` de `godot/app_userdata/DimEsgoto` são copiados para a pasta OpenEsg.
- O que já existe na pasta nova não é substituído.
- Fica um marcador, e com ele a migração não roda de novo. A pasta antiga fica intacta.

### T10-03: formatos ao abrir

- Abrir aceita `.oesg`, `.gpkg` e `.esg`.
- `exemplos/Rede coletora - Exemplo.oesg` (o exemplo do instalador da 1.1) abre e dimensiona com resultado aprovado.
- `exemplos/OpenEsg-Exemplo.dxf` é lido e não traz nome de usuário.
- Runner: `--abrir=tests/fixtures/rede_tl_meio_v3.esg` abre o projeto na inicialização. O registro da sessão mostra a conversão feita ao abrir e o encerramento normal.

### T10-04: perfis NBR e interceptor

- NBR 14486:2000 (`ajuste_rug` 4): I = ⌈0,0035·Qi^-0,47⌉ em 0,0001, com Qi ≥ 1,5 l/s, tensão mínima 0,6 Pa e n = 0,010.
- O perfil NBR com a Fórmula Universal é recusado. A NBR 14486 com material não PVC também.
- Interceptor (situação "Interceptor", NBR 12207): I = ⌈0,00035·Q^-0,47⌉ (Q em m³/s), tensão mínima 1,5 Pa e n = 0,013.
- O banco ganha a situação "Interceptor" ao carregar.
- O perfil NBR 9649 está no EVAL-101: I igual à fórmula arredondada, conferida de forma independente.

### T10-05: degraus e tipo-base

Rede TL → nó → PV com a chegada fixada, que dá desnível de 0,30 m (degrau) ou 0,80 m (tubo de queda):

| Nó | 0,30 m | 0,80 m |
|---|---|---|
| PV | PD | TQ |
| PV em rede 100% plástica | PD | TT |
| PI | ID | IQ |

- O tipo-base é guardado, e `Net.tipo_base_no` o devolve.
- Siglas no banco: PV-D, PI-D e PI-TQ.
- Sem o desnível, o nó volta ao tipo-base e não guarda mais o campo.

### T10-06: TIL de passagem

- Com 1 entrada e 1 saída, o TIL de passagem é válido. Ao ganhar a 2ª saída, vira PV.
- O banco carregado ganha o item com custo zero, a cadastrar.

### T10-07: banco de custos

- O banco padrão traz preços SINAPI de 10/2026 (SP). A tabela de reduções saiu.
- Num banco antigo, o SINAPI preenche só preço zerado: o PVC DN 200 zerado recebe R$ 171,96 com o código 41930, e o PVC DN 150 do usuário fica com R$ 7,69.
- Os materiais da 1.1 são acrescentados ao banco antigo.

### T10-08: exportação da planta pela janela

Rede de exemplo aprovada:

- Saídas › Exportar planta para DXF abre a janela, com o resumo "Rede com resultados aprovados e atuais.".
- Nos padrões 0 (SANCAD), 1 e 2 (personalizado), o DXF é válido, com o identificador do resultado e o nome de todos os trechos. No SANCAD, nomes provisórios "T<n>" saem como coletor-ordem.
- Os três padrões têm conjuntos de camadas diferentes.

### T10-09: menus

- Arquivo, Exibir, Camadas, Rede, Cálculos, Saídas, Banco de dados e Ajuda.
- A Ajuda mantém "Verificar atualizações…" e "Verificar atualizações ao abrir" (marcado), da 0.3.0.
- Exibir › Painel de camadas liga e desliga o painel.

### T10-10: módulos novos

- Verificar rede: o exemplo sai sem erro, e um nome de nó repetido é apontado.
- Mapa temático por diâmetro: uma cor por trecho e uma legenda.
- Edição em lote: a prévia altera os trechos marcados sem mexer no projeto.
- O GeoPackage do projeto é lido pelo leitor SQLite e pelo importador vetorial (camadas pvs e trechos).
- Saídas › Comparar padrões gráficos abre a janela.

### T10-11: atualização automática preservada

- O atualizador está presente, com a versão 1.2.0.
- O manifesto continua `dimesgoto-atualizacao.json`, com o formato `dimesgoto-atualizacao`. É o que as cópias 0.3.0-alpha.1 procuram, e `tools/build_release.py` publica o mesmo nome e formato.
- User-Agent: `OpenEsg/1.2.0`. A verificação ao abrir é ligada por padrão e só acontece no executável exportado.

### T10-12: regressão completa

Calculado pelo runner: fases 0 a 9 executadas na mesma rodada, sem FAIL.
