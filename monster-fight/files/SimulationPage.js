class SimulationPage {
    constructor(simulation) {
        this.simulation = simulation;
        this.gameCount = 4000;
        this.gamesPerStep = 50;
    }

    start() {
        const report = this.simulation.run(this.gamesPerStep);
        this.show(report);
        if (report.games < this.gameCount) {
            setTimeout(() => this.start(), 0);
        }
    }

    show(report) {
        const { games, reasons, cards } = report;
        const share = count => `${(100 * count / games).toFixed(1)}%`;
        document.getElementById('progress').textContent = `${games} / ${this.gameCount} games`;
        this.fillTable('summary', ['Result', 'Value'], [
            ['Wawel Dragon wins', share(report.winsByMonster[0])],
            ['Donkey Monkey wins', share(report.winsByMonster[1])],
            ['First player wins', share(report.firstPlayerWins)],
            ['Won by knockout', share(reasons.knockout)],
            ['Won on a track', share(reasons.red + reasons.blue)],
            ['Turns per player', (report.turns / games / 2).toFixed(1)],
            ['Unfinished games', report.unfinished]
        ]);
        this.fillTable('cards', ['Card', 'Bought per game', 'Buyer wins'], Object.entries(cards).map(([name, { bought, boughtByWinner }]) =>
            [name, (bought / games).toFixed(2), bought ? `${(100 * boughtByWinner / bought).toFixed(0)}%` : '-']));
    }

    fillTable(id, headers, rows) {
        const createRow = (tag, values) => `<tr>${values.map(value => `<${tag}>${value}</${tag}>`).join('')}</tr>`;
        document.getElementById(id).innerHTML = createRow('th', headers) + rows.map(row => createRow('td', row)).join('');
    }
}
