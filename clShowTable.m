function clShowTable(t,caption)
w=figure('Name',caption,'NumberTitle','off','MenuBar','none','ToolBar','none',...
    'Color',[.075 .095 .13],'Position',[80 120 960 420]);
uitable(w,'Units','normalized','Position',[.02 .17 .96 .79],...
    'Data',table2cell(t),'ColumnName',t.Properties.VariableNames,'ColumnWidth','auto');
uicontrol(w,'Style','pushbutton','String','Export CSV','Units','normalized',...
    'Position',[.02 .035 .19 .1],'Callback',@saveCSV);
    function saveCSV(~,~)
        [file,path]=uiputfile('*.csv','Save report','MIRA_report.csv');
        if ~isequal(file,0), writetable(t,fullfile(path,file)); end
    end
end
