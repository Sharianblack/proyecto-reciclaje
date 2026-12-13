--
-- PostgreSQL database dump
--

\restrict ppgVnJVkTc02EKpacIFPBmwsTXT1P5AA62skUk72CBb9XCkaHmCzCKR8WeJqq1Z

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

-- Started on 2026-12-13 13:32:46

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 228 (class 1259 OID 24577)
-- Name: canjes_recompensas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.canjes_recompensas (
    id_canje integer NOT NULL,
    id_ciudadano integer,
    id_negocio integer,
    puntos_gastados integer NOT NULL,
    codigo_cupon character varying(100) NOT NULL,
    fecha_canje timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    estado character varying(20) DEFAULT 'ACTIVO'::character varying
);


ALTER TABLE public.canjes_recompensas OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 24576)
-- Name: canjes_recompensas_id_canje_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.canjes_recompensas_id_canje_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.canjes_recompensas_id_canje_seq OWNER TO postgres;

--
-- TOC entry 5069 (class 0 OID 0)
-- Dependencies: 227
-- Name: canjes_recompensas_id_canje_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.canjes_recompensas_id_canje_seq OWNED BY public.canjes_recompensas.id_canje;


--
-- TOC entry 220 (class 1259 OID 16387)
-- Name: ciudadanos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ciudadanos (
    id_ciudadano integer NOT NULL,
    nombre character varying(100) NOT NULL,
    email character varying(100) NOT NULL,
    eco_puntos_acumulados integer DEFAULT 0,
    password character varying(255) DEFAULT '1234'::character varying NOT NULL,
    rol character varying(20) DEFAULT 'CIUDADANO'::character varying NOT NULL
);


ALTER TABLE public.ciudadanos OWNER TO postgres;

--
-- TOC entry 219 (class 1259 OID 16386)
-- Name: ciudadanos_id_ciudadano_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.ciudadanos_id_ciudadano_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.ciudadanos_id_ciudadano_seq OWNER TO postgres;

--
-- TOC entry 5070 (class 0 OID 0)
-- Dependencies: 219
-- Name: ciudadanos_id_ciudadano_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.ciudadanos_id_ciudadano_seq OWNED BY public.ciudadanos.id_ciudadano;


--
-- TOC entry 224 (class 1259 OID 16410)
-- Name: entregas_reciclaje; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.entregas_reciclaje (
    id_entrega integer NOT NULL,
    id_ciudadano integer,
    id_acopio integer,
    tipo_material character varying(50),
    peso_kg numeric(5,2),
    puntos_ganados integer,
    codigo_qr_seguro character varying(255),
    fecha_entrega timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.entregas_reciclaje OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 16409)
-- Name: entregas_reciclaje_id_entrega_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.entregas_reciclaje_id_entrega_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.entregas_reciclaje_id_entrega_seq OWNER TO postgres;

--
-- TOC entry 5071 (class 0 OID 0)
-- Dependencies: 223
-- Name: entregas_reciclaje_id_entrega_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.entregas_reciclaje_id_entrega_seq OWNED BY public.entregas_reciclaje.id_entrega;


--
-- TOC entry 226 (class 1259 OID 16431)
-- Name: negocios_locales; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.negocios_locales (
    id_negocio integer NOT NULL,
    nombre_negocio character varying(100) NOT NULL,
    recompensa_ofrecida character varying(200),
    costo_en_puntos integer NOT NULL
);


ALTER TABLE public.negocios_locales OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 16430)
-- Name: negocios_locales_id_negocio_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.negocios_locales_id_negocio_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.negocios_locales_id_negocio_seq OWNER TO postgres;

--
-- TOC entry 5072 (class 0 OID 0)
-- Dependencies: 225
-- Name: negocios_locales_id_negocio_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.negocios_locales_id_negocio_seq OWNED BY public.negocios_locales.id_negocio;


--
-- TOC entry 222 (class 1259 OID 16400)
-- Name: puntos_acopio; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.puntos_acopio (
    id_acopio integer NOT NULL,
    nombre_lugar character varying(100) NOT NULL,
    direccion character varying(200) NOT NULL
);


ALTER TABLE public.puntos_acopio OWNER TO postgres;

--
-- TOC entry 221 (class 1259 OID 16399)
-- Name: puntos_acopio_id_acopio_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.puntos_acopio_id_acopio_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.puntos_acopio_id_acopio_seq OWNER TO postgres;

--
-- TOC entry 5073 (class 0 OID 0)
-- Dependencies: 221
-- Name: puntos_acopio_id_acopio_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.puntos_acopio_id_acopio_seq OWNED BY public.puntos_acopio.id_acopio;


--
-- TOC entry 4884 (class 2604 OID 24580)
-- Name: canjes_recompensas id_canje; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.canjes_recompensas ALTER COLUMN id_canje SET DEFAULT nextval('public.canjes_recompensas_id_canje_seq'::regclass);


--
-- TOC entry 4876 (class 2604 OID 16390)
-- Name: ciudadanos id_ciudadano; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ciudadanos ALTER COLUMN id_ciudadano SET DEFAULT nextval('public.ciudadanos_id_ciudadano_seq'::regclass);


--
-- TOC entry 4881 (class 2604 OID 16413)
-- Name: entregas_reciclaje id_entrega; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_reciclaje ALTER COLUMN id_entrega SET DEFAULT nextval('public.entregas_reciclaje_id_entrega_seq'::regclass);


--
-- TOC entry 4883 (class 2604 OID 16434)
-- Name: negocios_locales id_negocio; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.negocios_locales ALTER COLUMN id_negocio SET DEFAULT nextval('public.negocios_locales_id_negocio_seq'::regclass);


--
-- TOC entry 4880 (class 2604 OID 16403)
-- Name: puntos_acopio id_acopio; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.puntos_acopio ALTER COLUMN id_acopio SET DEFAULT nextval('public.puntos_acopio_id_acopio_seq'::regclass);


--
-- TOC entry 5063 (class 0 OID 24577)
-- Dependencies: 228
-- Data for Name: canjes_recompensas; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.canjes_recompensas (id_canje, id_ciudadano, id_negocio, puntos_gastados, codigo_cupon, fecha_canje, estado) FROM stdin;
1	1	1	50	CUPON-1-1797104750374	2026-12-12 14:45:50.373049	ACTIVO
2	1	2	80	CUPON-1-1797105037960	2026-12-12 14:50:37.95807	ACTIVO
3	2	1	50	CUPON-2-1797117031287	2026-12-12 18:10:31.286216	ACTIVO
4	2	1	50	CUPON-2-1797117038185	2026-12-12 18:10:38.185832	USADO
5	2	1	50	CUPON-2-1797118086046	2026-12-12 18:28:06.0442	USADO
6	2	3	100	CUPON-2-1797118664388	2026-12-12 18:37:44.387882	USADO
\.


--
-- TOC entry 5055 (class 0 OID 16387)
-- Dependencies: 220
-- Data for Name: ciudadanos; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.ciudadanos (id_ciudadano, nombre, email, eco_puntos_acumulados, password, rol) FROM stdin;
1	Sharian	correo@ejemplo.com	470	1234	CIUDADANO
5	david	@gmail.com	0	$2b$12$yNu8qcsUEZ6MnkYFi8zDg.E5WOLC/igA9025J6qioebGLfC400xYm	CIUDADANO
3	Operador Acopio Central	acopio@quito.ec	0	123456	ACOPIO
2	David Sharian	gmail.com	5350	$2b$12$SDyu9R70a0aAiywqAnfpUe45T6hKz7mEhIBuTW0Ddq7KmuvVmXPWC	CIUDADANO
\.


--
-- TOC entry 5059 (class 0 OID 16410)
-- Dependencies: 224
-- Data for Name: entregas_reciclaje; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.entregas_reciclaje (id_entrega, id_ciudadano, id_acopio, tipo_material, peso_kg, puntos_ganados, codigo_qr_seguro, fecha_entrega) FROM stdin;
1	1	1	Plástico PET	2.50	50	QR_DEMO_1794375319505	2026-11-11 00:35:19.551075
2	1	1	Plástico PET	2.50	50	QR_DEMO_1794375963601	2026-11-11 00:46:03.643041
3	1	1	Plástico PET	2.50	50	QR_DEMO_1794377105595	2026-11-11 01:05:05.632198
4	1	1	Plástico PET	2.50	50	QR_ECO_1797104714052	2026-12-12 14:45:14.115983
5	1	1	Plástico PET	2.50	50	QR_ECO_1797104719039	2026-12-12 14:45:19.041667
6	1	1	Plástico PET	2.50	50	QR_ECO_1797104719727	2026-12-12 14:45:19.731914
7	1	1	Plástico PET	2.50	50	QR_ECO_1797104719927	2026-12-12 14:45:19.931657
8	1	1	Plástico PET	2.50	50	QR_ECO_1797104720421	2026-12-12 14:45:20.423117
9	1	1	Plástico PET	2.50	50	QR_ECO_1797104720443	2026-12-12 14:45:20.447488
10	1	1	Plástico PET	2.50	50	QR_ECO_1797104720426	2026-12-12 14:45:20.585897
11	1	1	Plástico PET	2.50	50	QR_ECO_1797104721422	2026-12-12 14:45:21.424993
12	1	1	Plástico PET	2.50	50	QR_ECO_1797104721631	2026-12-12 14:45:21.63437
13	2	1	Plástico PET	2.50	50	QR_ECO_2_1797116968472	2026-12-12 18:09:28.517014
14	2	1	Plástico PET	2.50	50	QR_ECO_2_1797117018582	2026-12-12 18:10:18.744941
15	2	1	Plástico PET	2.50	50	QR_ECO_2_1797117237655	2026-12-12 18:13:57.702995
16	2	1	Plástico PET	2.50	50	QR_ECO_2_1797118657177	2026-12-12 18:37:37.180975
17	2	1	Plástico PET	2.50	50	QR_ECO_2_1797118659493	2026-12-12 18:37:39.495047
18	2	1	Plástico PET	2.50	50	QR_ECO_2_1797118659665	2026-12-12 18:37:39.668082
19	2	1	Plástico PET	2.50	50	QR_ECO_2_1797118660097	2026-12-12 18:37:40.099405
20	2	1	Plástico PET	2.50	50	QR_ECO_2_1797118660509	2026-12-12 18:37:40.511404
21	2	1	Plástico PET	2.50	50	QR_ECO_2_1797120303859	2026-12-12 19:05:03.864328
22	2	1	Plástico PET	2.50	50	QR_ECO_2_1797120304375	2026-12-12 19:05:04.377104
23	2	1	Plástico PET	2.50	5000	QR_ECO_2_1797120308250	2026-12-12 19:05:08.253798
24	2	1	Plástico PET	2.50	50	QR_ECO_2_1797178323721	2026-12-13 11:12:03.866197
25	2	1	Plástico PET	2.50	50	QR_ECO_3_1797184368567	2026-12-13 12:52:48.671419
\.


--
-- TOC entry 5061 (class 0 OID 16431)
-- Dependencies: 226
-- Data for Name: negocios_locales; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.negocios_locales (id_negocio, nombre_negocio, recompensa_ofrecida, costo_en_puntos) FROM stdin;
1	Transporte Urbano Quito	1 Pasaje gratis en Trolebús / Ecovía	50
2	Panadería El Trigal	Café pasado + pan de yuca	80
3	Papelería Estudiantil	Descuento del 20% en impresiones	100
4	Cine Multicines	Combo personal de canguil y bebida	250
\.


--
-- TOC entry 5057 (class 0 OID 16400)
-- Dependencies: 222
-- Data for Name: puntos_acopio; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.puntos_acopio (id_acopio, nombre_lugar, direccion) FROM stdin;
1	Acopio Central	Centro Histórico
\.


--
-- TOC entry 5074 (class 0 OID 0)
-- Dependencies: 227
-- Name: canjes_recompensas_id_canje_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.canjes_recompensas_id_canje_seq', 6, true);


--
-- TOC entry 5075 (class 0 OID 0)
-- Dependencies: 219
-- Name: ciudadanos_id_ciudadano_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.ciudadanos_id_ciudadano_seq', 6, true);


--
-- TOC entry 5076 (class 0 OID 0)
-- Dependencies: 223
-- Name: entregas_reciclaje_id_entrega_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.entregas_reciclaje_id_entrega_seq', 25, true);


--
-- TOC entry 5077 (class 0 OID 0)
-- Dependencies: 225
-- Name: negocios_locales_id_negocio_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.negocios_locales_id_negocio_seq', 4, true);


--
-- TOC entry 5078 (class 0 OID 0)
-- Dependencies: 221
-- Name: puntos_acopio_id_acopio_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.puntos_acopio_id_acopio_seq', 1, true);


--
-- TOC entry 4900 (class 2606 OID 24588)
-- Name: canjes_recompensas canjes_recompensas_codigo_cupon_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.canjes_recompensas
    ADD CONSTRAINT canjes_recompensas_codigo_cupon_key UNIQUE (codigo_cupon);


--
-- TOC entry 4902 (class 2606 OID 24586)
-- Name: canjes_recompensas canjes_recompensas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.canjes_recompensas
    ADD CONSTRAINT canjes_recompensas_pkey PRIMARY KEY (id_canje);


--
-- TOC entry 4888 (class 2606 OID 16398)
-- Name: ciudadanos ciudadanos_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ciudadanos
    ADD CONSTRAINT ciudadanos_email_key UNIQUE (email);


--
-- TOC entry 4890 (class 2606 OID 16396)
-- Name: ciudadanos ciudadanos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ciudadanos
    ADD CONSTRAINT ciudadanos_pkey PRIMARY KEY (id_ciudadano);


--
-- TOC entry 4894 (class 2606 OID 16419)
-- Name: entregas_reciclaje entregas_reciclaje_codigo_qr_seguro_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_reciclaje
    ADD CONSTRAINT entregas_reciclaje_codigo_qr_seguro_key UNIQUE (codigo_qr_seguro);


--
-- TOC entry 4896 (class 2606 OID 16417)
-- Name: entregas_reciclaje entregas_reciclaje_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_reciclaje
    ADD CONSTRAINT entregas_reciclaje_pkey PRIMARY KEY (id_entrega);


--
-- TOC entry 4898 (class 2606 OID 16439)
-- Name: negocios_locales negocios_locales_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.negocios_locales
    ADD CONSTRAINT negocios_locales_pkey PRIMARY KEY (id_negocio);


--
-- TOC entry 4892 (class 2606 OID 16408)
-- Name: puntos_acopio puntos_acopio_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.puntos_acopio
    ADD CONSTRAINT puntos_acopio_pkey PRIMARY KEY (id_acopio);


--
-- TOC entry 4905 (class 2606 OID 24589)
-- Name: canjes_recompensas canjes_recompensas_id_ciudadano_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.canjes_recompensas
    ADD CONSTRAINT canjes_recompensas_id_ciudadano_fkey FOREIGN KEY (id_ciudadano) REFERENCES public.ciudadanos(id_ciudadano);


--
-- TOC entry 4906 (class 2606 OID 24594)
-- Name: canjes_recompensas canjes_recompensas_id_negocio_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.canjes_recompensas
    ADD CONSTRAINT canjes_recompensas_id_negocio_fkey FOREIGN KEY (id_negocio) REFERENCES public.negocios_locales(id_negocio);


--
-- TOC entry 4903 (class 2606 OID 16425)
-- Name: entregas_reciclaje entregas_reciclaje_id_acopio_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_reciclaje
    ADD CONSTRAINT entregas_reciclaje_id_acopio_fkey FOREIGN KEY (id_acopio) REFERENCES public.puntos_acopio(id_acopio);


--
-- TOC entry 4904 (class 2606 OID 16420)
-- Name: entregas_reciclaje entregas_reciclaje_id_ciudadano_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.entregas_reciclaje
    ADD CONSTRAINT entregas_reciclaje_id_ciudadano_fkey FOREIGN KEY (id_ciudadano) REFERENCES public.ciudadanos(id_ciudadano);


-- Completed on 2026-12-13 13:32:47

--
-- PostgreSQL database dump complete
--

\unrestrict ppgVnJVkTc02EKpacIFPBmwsTXT1P5AA62skUk72CBb9XCkaHmCzCKR8WeJqq1Z

