// Estampas del tablero de planificación. Tinta azul, aguadas y lápiz rojo.
// El texto vivo lo compone Godot para la ficha física y para su lectura de cerca.
import rough from "roughjs";

const pen = rough.generator();
const ink = "#292F38", pale = "#F8EBD2", red = "#A14035", blue = "#476172";
const fog = "#ACB1A5", shade = "#717F7F", snow = "#F9F0D9", dark = "#384550";

export function dispatch(kind) {
    let seed = 40371;
    const paths = [];
    const draw = (shape, args, stroke = ink, width = 2, fill = undefined, extra = {}) => {
        const d = pen[shape](...args, {
            seed: seed++, stroke, strokeWidth: width, fill, fillStyle: "solid",
            roughness: 0.78, bowing: 0.7, ...extra,
        });
        for (const p of pen.toPaths(d)) {
            // El redondeo mantiene ligeras las láminas sin perder el temblor.
            const path = p.d.replace(/-?\d+\.\d+/g, n => String(Math.round(Number(n) * 10) / 10));
            paths.push(`<path d="${path}" stroke="${p.stroke}" stroke-width="${p.strokeWidth}" fill="${p.fill ?? "none"}"/>`);
        }
    };
    const line = (x, y, a, b, c = ink, w = 2) => draw("line", [x, y, a, b], c, w);
    const poly = (pts, fill, c = ink, w = 2) => draw("polygon", [pts], c, w, fill);
    const box = (x, y, w, h, fill, c = ink, weight = 2) => draw("rectangle", [x, y, w, h], c, weight, fill);
    const disk = (x, y, d, fill, c = ink, w = 2) => draw("circle", [x, y, d], c, w, fill);
    const hatch = (pts, gap = 7) => draw("polygon", [pts], "none", 0, ink,
        {fillStyle: "hachure", hachureAngle: -35, hachureGap: gap, fillWeight: 1.15});
    const curve = (pts, c = ink, w = 2) => draw("curve", [pts], c, w);

    // Hoja de la libreta del padre. La pauta queda debajo de la caligrafía.
    if (kind === "nota") {
        poly([[13,19],[457,16],[499,62],[497,619],[388,622],[381,615],[375,621],
              [85,626],[15,616],[18,327],[24,320],[16,316]],pale,"#917D62",3);
        poly([[457,16],[454,68],[498,62]],"#D6C098","#A59273");
        for (let i=0; i<7; i++) line(34,195+62*i,478,191+62*i,"#B6C0B4",1.3);
        line(35,131,474,127,red,2);
        line(36,136,473,132,red,1);
        line(42,36,40,602,"#C98270",1.2);
        disk(260,44,32,"#AC9177","#AC9177");
        disk(256,38,30,red,ink,2.5);
        disk(252,32,7,"#F0B79B","#F0B79B");
        return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="640" viewBox="0 0 512 640" stroke-linecap="round" stroke-linejoin="round">\n${paths.join("\n")}\n</svg>\n`;
    }
    // Cartulina con una esquina doblada, dos perforaciones y líneas de imprenta.
    poly([[16,22],[72,19],[612,21],[620,25],[624,21],[1257,18],[1301,62],[1304,755],
        [1234,754],[1225,750],[1218,754],[468,757],[464,750],[458,756],[17,754]], "#EDDFC0", "#927F63");
    poly([[1257,19],[1254,68],[1300,63]], "#C9B48E", "#998362");
    poly([[1258,19],[1259,59],[1300,62]], pale, "#BBA680");
    for (const y of [235,538]) {
        disk(41,y,19,"#B39F7E","#948467");
        disk(42,y+2,14,"#443930","#634E38");
    }
    for (const y of [104,110,633,713]) line(64,y,1260,y,blue,y === 104 ? 3 : 1.4);
    for (let i=0; i<5; i++) line(623,292+i*52,1255,292+i*52,"#A4A699",1.1);
    line(602,138,602,607,"#AD5A4A",1.4);
    for (let i=0; i<3; i++) line(66+i*11,48,66+i*11,84,red,6);
    // Estampa impresa con margen, cableado, bloques al fondo y pisadas en la nieve.
    box(79,159,489,391,"#BBA783","#BBA783");
    box(70,149,490,391,snow,"#A39677",1.5);
    box(85,164,460,349,"#CDD0BE",blue,1.4);
    for (let i=0; i<6; i++) {
        const x=88+i*76, y=236+((i*73+kind*25)%94);
        box(x,y,74,425-y,fog,shade,1);
        line(x-1,y,x+74,y,shade,3);
        for (let k=0; k<3; k++) for (let j=0; j<3; j++) {
            if ((i+j+k)%5 !== 0) box(x+8+k*23,y+11+j*21,10,12,shade,shade,0.6);
        }
        if (i%3 === 0) {
            line(x+34,y,x+34,y-36,shade,1.6);
            line(x+21,y-30,x+47,y-32,shade,1);
        }
    }
    poly([[86,416],[168,405],[299,423],[490,401],[544,406],[544,512],[86,512]],snow,shade,1);
    for (const x of [120,494]) {
        line(x,437,x+8,193,dark,6);
        line(x-12,214,x+26,214,dark,4);
        line(x-7,221,x+22,221,dark,2);
    }
    for (let n=0; n<2; n++) curve([[89,201+n*13],[129,212+n*9],[307,249+n*9],
        [502,212+n*9],[543,223+n*8]],dark,1.5);
    for (const [x,y] of [[336,209],[357,192],[380,215],[198,190]]) {
        curve([[x-9,y-4],[x,y+2],[x+7,y-6]],ink,2.4);
    }
    poly([[96,457],[339,480],[514,441],[377,434],[237,434]],fog,fog);
    hatch([[96,457],[339,480],[514,441],[377,434],[237,434]],6);
    if (kind === 0) {
        // Quiosco de prensa. El letrero de la fachada se compone en cirílico.
        poly([[143,292],[394,276],[394,462],[143,445]],"#627D7B");
        poly([[394,276],[484,304],[484,434],[394,462]],dark);
        poly([[146,321],[392,312],[392,396],[146,391]],dark);
        for (let i=0; i<6; i++) {
            const x=151+i*40;
            poly([[x,324],[x+32,322],[x+31,346+i%3*9],[x+19,338],[x+7,370]],fog,shade,1);
            line(x-3,318,x-3,394,"#97A79D",3);
            line(x-3,401,x-3,442+i*3,ink,1.6);
            line(x,403,x,442+i*3,"#95A697",1);
        }
        for (let i=0; i<3; i++) {
            line(410+i*25,318+i*6,410+i*25,450-i*7,ink,3);
            line(411+i*25,326+i*6,411+i*25,385-i*3,shade,5);
        }
        hatch([[395,278],[483,302],[483,432],[395,459]]);
        poly([[141,287],[395,271],[395,312],[141,324]],red);
        poly([[126,279],[396,263],[501,292],[488,306],[392,276],[132,293]],ink);
        poly([[126,279],[181,268],[338,261],[397,257],[498,288],[393,270]],snow);
        poly([[217,392],[304,392],[302,401],[209,399]],snow);
        for (let i=0; i<4; i++) box(317+i*15,375-i*3,12,18,"#BFB59C",ink,1);
        box(165,349,34,38,pale);
        for (let i=0; i<5; i++) line(169,356+i*5,192-i,356+i*5,ink,1);
    } else if (kind === 1) {
        // Fábrica de ladrillo con respiraderos, aisladores y los dos rayos.
        poly([[146,298],[352,272],[352,464],[146,443]],"#BF9375");
        poly([[352,272],[470,314],[470,434],[352,464]],"#735F53");
        for (let i=0; i<12; i++) {
            line(149,306+i*12,352,287+i*15,"#895E4C",1.1);
            for (let j=0; j<6; j++) {
                const x=157+j*32+i%2*13, y=306+i*12+(x-149)*(-19+i*3)/203;
                line(x,y,x,y+12,"#875C4B",1);
            }
        }
        for (let i=0; i<3; i++) {
            const x=279+i*31;
            line(x,294,x,239,ink,4);
            for (let j=0;j<4;j++) box(x-7,247+j*7,14,4,pale,ink,1);
            curve([[x,242],[x+27,233],[476,251+i*8],[500,214+i*4]],ink,1.4);
            box(371+i*30,327+i*9,17,77-i*6,dark);
            for (let j=0;j<7;j++) line(372+i*30,334+i*8+j*9,386+i*30,336+i*8+j*9,shade,2);
        }
        hatch([[352,278],[470,318],[470,431],[352,461]]);
        poly([[130,290],[351,261],[483,308],[477,320],[351,276],[135,305]],dark);
        poly([[130,290],[197,274],[353,255],[471,300],[353,265]],snow);
        box(212,329,77,121,shade,ink,4);
        for (const y of [340,393,437]) line(215,y,285,y,dark,4);
        for (const x of [250,321]) {
            poly([[x-17,382],[x,352],[x+17,382]],"#E5B854");
            draw("linearPath",[[[x-2,359],[x+4,368],[x-3,368],[x+3,378]]],ink,3);
        }
    } else {
        // Tiendas de lona, una abierta hacia el espectador, y sus vientos.
        for (const [x,y,s] of [[235,319,0.65],[98,345,0.6],[178,357,1]]) {
            const at = (...v) => v.map(([a,b]) => [x+a*s,y+b*s]);
            poly(at([0,25],[75,-46],[140,19],[136,103],[5,92]),"#9B9775");
            poly(at([140,19],[300,-6],[298,71],[136,103]),"#6F755F");
            poly(at([75,-46],[235,-65],[300,-6],[140,19]),"#A8A584");
            poly(at([75,-46],[235,-65],[278,-30],[153,-7],[133,-19],[118,-12]),snow,shade,1);
            poly(at([41,95],[50,24],[93,23],[102,100]),dark);
            hatch(at([140,19],[300,-6],[298,71],[136,103]));
            for (const a of [154,199,244,289]) {
                const b = 17-(a-140)*0.15;
                draw("line",at([a,b],[a+36,89-(a-140)*0.15]),ink,1.6);
                draw("line",at([a,b],[a-5,98-(a-140)*0.2]),ink,2);
            }
            draw("line",at([3,24],[-27,105]),ink,1.6);
            draw("line",at([42,22],[105,22]),dark,6*s);
        }
    }
    for (let k=0;k<17;k++) {
        const x=94+((k*171)%409), y=470+(k*73)%38;
        line(x,y,x+10+(k%4)*7,y-2,shade,1.25);
    }
    for (const [x,y] of [[102,460],[132,461],[492,464],[509,439]]) {
        for (let i=-2;i<=2;i++) line(x,y,x+i*8,y-16-(i%2)*7,dark,1.4);
    }
    // Cinta adhesiva sobre la estampa y chincheta de esmalte.
    poly([[165,168],[158,134],[296,121],[300,157]],"#D8C497","#BFA978",1);
    for (const [x,y] of [[657,32]]) {
        disk(x+4,y+6,30,"#A58A6F","#A58A6F");
        disk(x,y,28,red,ink,2.5);
        disk(x-3,y-5,7,"#F0B79B","#F0B79B");
    }
    return `<svg xmlns="http://www.w3.org/2000/svg" width="1320" height="776" viewBox="0 0 1320 776" stroke-linecap="round" stroke-linejoin="round">\n${paths.join("\n")}\n</svg>\n`;
}
