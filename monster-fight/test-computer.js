class ComputerRuleChecks extends RuleChecks {
    run() {
        const computer = new ComputerPlayer(new Dice().faces);

        const chance = computer.planner.plan(6, 2, counts => counts.red >= 3 ? 1 : 0).expectedWorth;
        this.check('the computer knows that 3 red dice come up in 49.98% of turns', Math.abs(chance - 0.4998) < 0.0001);

        let duel = this.startDuel('AAHBES');
        duel.opponent.monster.hp = 3;
        this.check('it keeps attack dice when the opponent is almost dead', computer.chooseKeptDice(duel).join() === '0,1');

        const blow = new BlowCard();
        duel = this.startResolved('EEEEEE');
        duel.market.faceUp = [new TrapCard(), blow, new ClawsCard()];
        duel.opponent.monster.hp = 2;
        this.check('it buys Blow when that wins the game', computer.choosePurchase(duel).card === blow);

        const report = new Simulation(1).run(20);
        this.check('20 games between computers all end with a winner', report.games === 20 && report.unfinished === 0);
        return this.results;
    }
}
