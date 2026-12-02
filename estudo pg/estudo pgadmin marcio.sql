
CREATE SCHEMA vendas;

CREATE TABLE vendas.cliente(
	id_cliente serial PRIMARY KEY,
	nome VARCHAR(255) NOT NULL,
	CPF char(11) UNIQUE NOT NULL,	
	email VARCHAR(50) NOT NULL
);

CREATE TABLE vendas.categoria(
	id_categoria serial PRIMARY KEY,
	nome VARCHAR(50)
);
CREATE TABLE vendas.produto(
	id_produto SERIAL PRIMARY KEY,
	nome VARCHAR(100) NOT NULL,
	preco NUMERIC(10,2),
	estoque INT,
	id_categoria INT,

FOREIGN KEY (id_categoria)
		REFERENCES vendas.categoria(id_categoria)
		ON DELETE CASCADE ON UPDATE CASCADE		   --cascade cascade pq se apagar a categoria, apaga tbm os produtos e se der o update nos id atualiza os produtos tbm
);

ALTER TABLE vendas.produto
	ADD CHECK (preco > 0),
	ADD CHECK(estoque >=0);


CREATE TABLE vendas.pedido (
	id_pedido SERIAL PRIMARY KEY,
	data_pedido TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
	valor_total NUMERIC(10,2),
	status VARCHAR(20) CHECK (status IN('PENDENTE', 'PAGO', 'CANCELADO')),
	id_cliente INT,

	FOREIGN KEY (id_cliente)
	REFERENCES vendas.cliente(id_cliente)
	ON DELETE SET NULL ON UPDATE CASCADE  --set null pq se apagar o cliente os pedidos vao atualizar e ficar nulos
);

CREATE TABLE vendas.itens_pedido(
	id_produto INT,
	id_pedido INT,
	PRIMARY KEY (id_pedido, id_produto),
	quantidade INT NOT NULL CHECK (quantidade > 0),
	preco_unitario NUMERIC(10,2) CHECK (preco_unitario >0),
	

	FOREIGN KEY (id_produto)
	REFERENCES vendas.produto(id_produto)
	ON DELETE CASCADE ON UPDATE CASCADE,  --apaga/atualiza os itens junto com o produto
	
	FOREIGN KEY (id_pedido)
	REFERENCES vendas.pedido(id_pedido)
	ON DELETE RESTRICT ON UPDATE CASCADE  --impede apagar pedido com itens e atualiza o ID
);

--

INSERT INTO vendas.categoria (nome) 
VALUES 
('eletronicos'), 
('livros'), 
('lanche');


INSERT INTO vendas.cliente (nome, cpf, email,id_cliente) 
VALUES 
('rodrigo', '12345678901', 'rods@gmail.com',1), 
('igor', '12312312312', 'igor@gmail.com',2), 
('macaco', '23456789012', 'taliba@gmail.com',3);


INSERT INTO vendas.produto (nome, preco, estoque, id_produto)
VALUES
('whey', 100, 20,1),
('cocaina', 200, 30,2),
('cocazero', 15, 50,3);


INSERT INTO vendas.pedido 
(data_pedido, valor_total, status, id_cliente, id_pedido)
VALUES 
('2024-01-01 10:30:59', 100, 'PENDENTE', 3,1),
('2026-10-07 10:05:38', 200, 'PAGO', 1,2),
('2025-08-10 22:42:42', 130, 'PAGO', 1,3);


INSERT INTO vendas.itens_pedido 
(quantidade, preco_unitario, id_pedido, id_produto)
VALUES
(1, 100, 1, 1),
(1, 200, 2, 2),
(1, 100, 3, 1),
(2, 15, 3, 3);
	
--
--7:essa view facilita a consulta dos produtos, junta os dados da tabela produto com o nome da categoria

CREATE OR REPLACE VIEW vendas.vw_produtoD AS
SELECT
    p.id_produto,
    p.nome AS nome_produto,
    p.preco,
    p.estoque,
    c.nome AS nome_categoria
FROM vendas.produto p
INNER JOIN vendas.categoria c
    ON p.id_categoria = c.id_categoria;

--8:essa view consulta os clientes e seus pedidos( ate os que nao compraram aparece)
CREATE VIEW vendas.vw_resumo_clientes AS
SELECT
    cl.id_cliente,
    cl.nome AS nome_cliente,
    COUNT(pd.id_pedido) AS total_pedidos,
    COALESCE(SUM(pd.valor_total), 0.00) AS valor_total_gasto
FROM vendas.cliente cl
LEFT JOIN vendas.pedido pd
    ON cl.id_cliente = pd.id_cliente
GROUP BY cl.id_cliente, cl.nome;

--10:essa view mostra os pedidos pendentes 
CREATE OR REPLACE VIEW vendas.vw_pedidos_pendentes AS
SELECT
    p.id_pedido,
    p.data_pedido,
    p.valor_total,
    COALESCE(c.nome, 'Cliente Removido') AS nome_cliente,
    c.email AS email_cliente
FROM vendas.pedido p
LEFT JOIN vendas.cliente c
    ON p.id_cliente = c.id_cliente
WHERE p.status = 'PENDENTE';

