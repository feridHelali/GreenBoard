using System.Windows;
using System.Windows.Input;
using System.Windows.Media;

namespace InfiniteCanvas.App.Views;

/// <summary>Fenêtre de saisie du numéro de série (fin de l'essai, ou activation à la demande).</summary>
public partial class LicenceKeyWindow : Window
{
    private const string Placeholder = "GB-XXXXX-XXXXX-XXXXX-XXXXX";

    public string Key => KeyBox.Text == Placeholder ? "" : KeyBox.Text.Trim();

    /// <param name="allowDemo">Faux quand l'essai est terminé : le bouton « Mode démo » est masqué.</param>
    public LicenceKeyWindow(bool allowDemo = true)
    {
        InitializeComponent();
        KeyBox.Text = Placeholder;
        DemoButton.Visibility = allowDemo ? Visibility.Visible : Visibility.Collapsed;
    }

    private void Ok_Click(object sender, RoutedEventArgs e)
    {
        if (LicenseManager.IsValidKey(Key))
        {
            LicenseManager.Save(Key);
            DialogResult = true;
            Close();
        }
        else
        {
            MessageBox.Show(this,
                "Numéro de série non reconnu. Vérifiez la saisie (GB-XXXXX-XXXXX-XXXXX-XXXXX).\n\n" +
                "Pas encore de numéro ? Demandez-le à Alfa Computers (voir Aide › À propos).",
                "GreenBoard", MessageBoxButton.OK, MessageBoxImage.Warning);
        }
    }

    private void Demo_Click(object sender, RoutedEventArgs e)
    {
        DialogResult = false;
        Close();
    }

    private void KeyBox_GotFocus(object sender, RoutedEventArgs e)
    {
        if (KeyBox.Text == Placeholder)
        {
            KeyBox.Text = "";
            KeyBox.Foreground = (Brush)FindResource("IconBrush");
        }
    }

    private void KeyBox_LostFocus(object sender, RoutedEventArgs e)
    {
        if (string.IsNullOrWhiteSpace(KeyBox.Text))
        {
            KeyBox.Text = Placeholder;
            KeyBox.Foreground = Brushes.Gray;
        }
    }

    /// <summary>N'accepte que les caractères d'un numéro de série et les séparateurs.</summary>
    private void KeyBox_PreviewTextInput(object sender, TextCompositionEventArgs e) =>
        e.Handled = !e.Text.All(SerialKey.IsInputChar);
}
