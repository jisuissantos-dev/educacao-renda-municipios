"""
Projeto de Banco de Dados - Fase 01
Tema: Educação e renda dos municípios
Script para download automático dos dados do IBGE (Localidades, PIB e População) via API.

AVISO DE USO DE IA: 
Este código foi estruturado e comentado com o auxílio de Inteligência Artificial (Gemini), 
conforme autorizado pelo professor Pedro Paz.
"""

import os
import requests

# Cria a pasta de dados originais se ela não existir
os.makedirs("dados/originais", exist_ok=True)

# Dicionário com os endpoints das APIs do IBGE utilizados no projeto
urls_ibge = {
    "municipios_ibge.json": "https://servicodados.ibge.gov.br/api/v1/localidades/municipios",
    "pib_municipios_2023.json": "https://servicodados.ibge.gov.br/api/v3/agregados/5938/periodos/2023/variaveis/37?localidades=N6[all]",
    "populacao_municipios_2022.json": "https://servicodados.ibge.gov.br/api/v3/agregados/6579/periodos/2022/variaveis/9324?localidades=N6[all]"
}

print("Iniciando o download dos dados do IBGE via API...\n")

for nome_arquivo, url in urls_ibge.items():
    caminho_completo = os.path.join("dados/originais", nome_arquivo)
    try:
        print(f"Baixando: {nome_arquivo}...")
        resposta = requests.get(url)
        
        # Verifica se a requisição deu certo (código 200)
        if resposta.status_code == 200:
            with open(caminho_completo, "w", encoding="utf-8") as f:
                f.write(resposta.text)
            print(f"Sucesso! Salvo em: {caminho_completo}\n")
        else:
            print(f"Erro ao baixar {nome_arquivo}. Código HTTP: {resposta.status_code}\n")
            
    except Exception as e:
        print(f"Ocorreu um erro inesperado ao baixar {nome_arquivo}: {e}\n")

print("Processo de download finalizado!")