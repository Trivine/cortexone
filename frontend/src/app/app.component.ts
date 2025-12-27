import { Component } from '@angular/core';

@Component({
  selector: 'app-root',
  templateUrl: './app.component.html',
  styleUrls: ['./app.component.css']
})
export class AppComponent {
  activeTab: string = 'chat';

  setActiveTab(tab: string) {
    this.activeTab = tab;
  }
}

