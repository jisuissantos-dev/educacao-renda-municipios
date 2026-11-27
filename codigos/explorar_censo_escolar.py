# ======================================================================
# Projeto de Banco de Dados I - Fase 01
# Tema: Educação e renda dos municípios
# Parte: Censo Escolar 2023 (INEP) - infraestrutura das escolas
#
# Aluno: Gabriel Alves da Silva
# Este código foi feito com ajuda de IA (Claude, da Anthropic).
# Link 1 público da conversa: https://claude.ai/share/4d22b9eb-d65e-4051-b71e-a570c3ea2d7e
# Link 2 público da conversa: https://claude.ai/share/849dd1f8-9da4-4213-ba8e-b8cf5ae26ddc
#
# Origem dos dados: microdados do Censo Escolar 2023, baixados do site do INEP
# (o INEP só oferece download de arquivo, não tem API).
# ======================================================================
 
import os
import pandas as pd
 
# --- Caminhos: este arquivo fica em codigos/, e a pasta dados/ fica na raiz do projeto ---
pasta_codigos = os.path.dirname(os.path.abspath(__file__))
pasta_raiz = os.path.dirname(pasta_codigos)  # sobe uma pasta
arquivo_original = os.path.join(pasta_raiz, "dados", "originais", "microdados_ed_basica_2023.csv")
pasta_saida = os.path.join(pasta_raiz, "dados", "organizados")
os.makedirs(pasta_saida, exist_ok=True)
 
# Deixa as tabelas largas o bastante para não serem cortadas com "..."
pd.set_option("display.width", 150)
pd.set_option("display.max_columns", None)
 
# --- Função que escreve na tela e no resultado.txt ao mesmo tempo ---
txt = open(os.path.join(pasta_codigos, "resultado.txt"), "w", encoding="utf-8")
 
def mostrar(texto=""):
    print(texto)
    txt.write(str(texto) + "\n")
 
# --- Colunas usadas (o arquivo original tem mais de 400) ---
colunas = ["CO_ENTIDADE", "NO_ENTIDADE", "CO_MUNICIPIO", "NO_MUNICIPIO", "SG_UF",
           "NO_REGIAO", "TP_DEPENDENCIA", "TP_SITUACAO_FUNCIONAMENTO", "TP_LOCALIZACAO",
           "IN_BIBLIOTECA", "IN_INTERNET", "IN_BANDA_LARGA",
           "IN_LABORATORIO_INFORMATICA", "IN_LABORATORIO_CIENCIAS", "QT_MAT_BAS"]
 
# Colunas de infraestrutura (1 = tem, 0 = não tem)
infra = ["IN_BIBLIOTECA", "IN_INTERNET", "IN_BANDA_LARGA",
         "IN_LABORATORIO_INFORMATICA", "IN_LABORATORIO_CIENCIAS"]
 
# --- Lê o arquivo: o INEP usa ";" como separador e codificação latin-1 ---
df = pd.read_csv(arquivo_original, sep=";", encoding="latin-1", usecols=colunas)
df = df[colunas]  # deixa as colunas na ordem da lista
 
mostrar("CENSO ESCOLAR 2023 - EXPLORAÇÃO DOS DADOS")
mostrar("Cada linha do arquivo é uma escola.")
 
# 1. Colunas e tipos
mostrar("\n1. COLUNAS E TIPOS")
mostrar(df.dtypes.to_frame("tipo"))
mostrar(f"Total de escolas: {len(df)}")
 
# 2. Nulos (campos vazios) e repetidos
mostrar("\n2. NULOS E REPETIDOS")
nulos = df.isna().sum()
mostrar("Colunas com nulos (quantidade):")
mostrar(nulos[nulos > 0].to_frame("nulos"))
mostrar(f"Escolas repetidas (mesmo código): {df['CO_ENTIDADE'].duplicated().sum()}")
 
# 3. Valores estranhos: códigos que não existem na legenda
mostrar("\n3. VALORES ESTRANHOS")
mostrar("Rede (1 federal, 2 estadual, 3 municipal, 4 privada):")
mostrar(df["TP_DEPENDENCIA"].value_counts().sort_index().to_frame("escolas"))
mostrar("Situação (1 em atividade, 2 paralisada, 3 extinta):")
mostrar(df["TP_SITUACAO_FUNCIONAMENTO"].value_counts().sort_index().to_frame("escolas"))
mostrar("Localização (1 urbana, 2 rural):")
mostrar(df["TP_LOCALIZACAO"].value_counts().sort_index().to_frame("escolas"))
 
fora = (~df["TP_DEPENDENCIA"].isin([1, 2, 3, 4])).sum()
fora += (~df["TP_SITUACAO_FUNCIONAMENTO"].isin([1, 2, 3])).sum()
fora += (~df["TP_LOCALIZACAO"].isin([1, 2])).sum()
mostrar(f"Códigos fora da legenda: {fora}")
 
# Os nulos de infraestrutura só aparecem em escolas paralisadas ou extintas,
# porque elas não respondem essa parte do censo.
ativas = df[df["TP_SITUACAO_FUNCIONAMENTO"] == 1]
mostrar(f"Nulos de biblioteca em escolas em atividade: {ativas['IN_BIBLIOTECA'].isna().sum()}")
mostrar("(nulo = escola paralisada ou extinta, que não responde o censo)")
 
# 4. Código do município (o IBGE usa 7 dígitos)
mostrar("\n4. CÓDIGO DO MUNICÍPIO")
sete = (df["CO_MUNICIPIO"].astype(str).str.len() == 7).sum()
mostrar(f"Escolas com código de 7 dígitos: {sete} de {len(df)}")
mostrar(f"Municípios diferentes: {df['CO_MUNICIPIO'].nunique()}")
 
# 5. Recorte: escolas públicas (rede 1, 2 ou 3) em atividade (situação 1)
mostrar("\n5. RECORTE: ESCOLAS PÚBLICAS EM ATIVIDADE")
recorte = df[df["TP_DEPENDENCIA"].isin([1, 2, 3]) & (df["TP_SITUACAO_FUNCIONAMENTO"] == 1)]
mostrar(f"Escolas no recorte: {len(recorte)} de {len(df)}")
 
nulos_recorte = recorte.isna().sum()
mostrar("Nulos que sobram no recorte:")
mostrar(nulos_recorte[nulos_recorte > 0].to_frame("nulos"))
mostrar("(banda larga vazia = escola sem internet; matrículas vazias = confirmar no dicionário do INEP)")
 
# Salva o recorte em dados/organizados
recorte.to_csv(os.path.join(pasta_saida, "censo_escolar_2023_publicas.csv"), index=False, encoding="utf-8")
mostrar("Arquivo salvo: censo_escolar_2023_publicas.csv")
 
# 6. Infraestrutura por região
# Nulo vira 0 (não tem) só nesta conta. A média de uma coluna 0/1 é a proporção de escolas que têm.
mostrar("\n6. INFRAESTRUTURA POR REGIÃO (% de escolas que têm)")
por_regiao = (recorte[infra].fillna(0).groupby(recorte["NO_REGIAO"]).mean() * 100).round(1)
por_regiao.insert(0, "escolas", recorte["NO_REGIAO"].value_counts())
mostrar(por_regiao)
 
txt.close()