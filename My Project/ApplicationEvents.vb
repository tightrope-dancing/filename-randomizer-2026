Imports System.IO
Imports System.Runtime.InteropServices

Namespace My

    ' The app runs as a single instance (see IsSingleInstance in Application.Designer.vb): each further
    ' launch, such as right-clicking another folder in Explorer, hands its arguments to the open window.
    Partial Friend Class MyApplication

        Private Const ASFW_ANY As Integer = -1

        <DllImport("user32.dll")>
        Private Shared Function AllowSetForegroundWindow(dwProcessId As Integer) As <MarshalAs(UnmanagedType.Bool)> Boolean
        End Function

        ' Runs in every launch before the single-instance check. The new process is the one Windows lets
        ' come to the front after the user's click, so it passes that right on to the open window.
        Shared Sub New()
            AllowSetForegroundWindow(ASFW_ANY)
        End Sub

        Private Sub MyApplication_StartupNextInstance(sender As Object, e As ApplicationServices.StartupNextInstanceEventArgs) Handles Me.StartupNextInstance
            e.BringToForeground = True
            Dim window As MainForm = TryCast(Me.MainForm, MainForm)
            If window Is Nothing Then Return
            For Each argument As String In e.CommandLine
                If Directory.Exists(argument) Then window.QueueFolder(argument)
            Next
            window.Activate()
        End Sub

    End Class

End Namespace
