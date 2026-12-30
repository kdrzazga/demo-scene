class SquadFightScene extends BattleScene {
    constructor() {
        super('SquadFightScene');
        this.victoryText = 'Your side writes the report';
        this.defeatText = 'The other side writes the report';
        this.continueLabel = 'Continue';
        this.mood = 'finalFight';
    }

    createBattle() {
        this.conspiracy = this.registry.get('conspiracy');
        const { believers, doubters } = this.registry.get('verdict');
        const bestiary = new Bestiary();
        this.opponents = new Map(doubters.map(guard => [bestiary.createOpponent(guard), guard]));
        const battle = new Battle([this.conspiracy.traitor, ...believers], [...this.opponents.keys()], this.conspiracy.dice);
        battle.playersGuard = this.conspiracy.traitor;
        return battle;
    }

    createStage() {
        this.prepareStage({ seed: 'hideout', journal: this.registry.get('sewers')?.journal });
    }

    leaveBattlefield() {
        this.opponents.forEach((guard, opponent) => {
            guard.hp = opponent.hp;
        });
        this.scene.start('EndingScene', { endingKey: 'guardAgainstGuard' });
    }
}
