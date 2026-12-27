--!strict
-- Louvre installs this declaration alongside the package for Luau tooling.
local ui = require("@sdk/ui")
type Node = ui.Node
type Child = Node | ui.Binding<Node>
type Text = ui.Prop<string>
type Flag = ui.Prop<boolean>
type Number = ui.Prop<number>
type Change<T> = (T) -> ()
export type Mode = "light" | "dark"
export type Scheme = "outremer" | "grenat" | "malachite"
export type Theme = {
    mode:Mode?, scheme:Scheme?,
}
export type Tone = "accent" | "neutral" | "success" | "danger" | "warning"
export type Size = "sm" | "md" | "lg"
export type Variant = "primary" | "ink" | "soft" | "outline" | "quiet" | "danger"
export type TextRole = "display" | "heading" | "title" | "body" | "label" | "small" | "caption" | "eyebrow" | "value"
export type IconName =
    "right" | "left" | "upRight" | "next" | "previous" | "down" | "up" | "plus" | "minus" | "close" |
    "check" | "moon" | "sun" | "search" | "bookmark" | "heart" | "copy" | "open" | "download" |
    "grid" | "list" | "menu" | "layers" | "ticket" | "calendar" | "mail" | "clock" | "info" |
    "warning" | "done" | "code" | "book" | "prism" | "diamond" | "person" | "reset" |
    "star" | "home" | "edit" | "trash" | "pin" | "share" | "filter" | "folder" | "image" | "lock" | "bell" | "play"
export type IconProps = {
    id:string?, name:IconName, label:Text?, color:Text?, size:number?, stroke:number?, solid:boolean?,
}
export type TextProps = {
    id:string?, style:ui.Style?,
    role:TextRole?, text:Text?, [number]:Text, label:Text?, color:Text?, size:Number?, weight:Number?,
    width:Number?, grow:Flag?, animate:ui.Animation?,
}

export type ButtonProps = {
    id:string?, style:ui.Style?,
    disabled:Flag?, autofocus:boolean?, shortcut:string?,
    variant:Variant?, size:Size?, round:boolean?, height:number?, iconSize:number?,
    onClick:(()->())?, solid:boolean?, animate:ui.Animation?,
    text:Text?, [number]:Text, label:Text?, icon:IconName?, trailing:IconName?, width:Number?, grow:boolean?,
}
export type IconButtonProps = {
    id:string?, style:ui.Style?,
    disabled:Flag?, autofocus:boolean?, shortcut:string?,
    variant:Variant?, size:Size?, round:boolean?, height:number?, iconSize:number?,
    onClick:(()->())?, solid:boolean?, animate:ui.Animation?,
    icon:IconName, label:Text,
}
export type StepperProps = {
    style:ui.Style?,
    id:string, model:ui.State<number>, min:number?, max:number?, step:number?, width:number?, size:Size?,
    disabled:Flag?, format:((number)->string)?, onChange:Change<number>?,
    decreaseLabel:Text?, increaseLabel:Text?,
}
export type Item = {
    key:string, text:Text?, label:Text?, icon:IconName?, disabled:Flag?, shortcut:string?, width:number?,
}
export type GroupProps = {
    style:ui.Style?,
    id:string, model:ui.State<string>, items:{Item}, width:number?, height:number?, grow:boolean?,
    gap:number?, wrap:boolean?, fontSize:number?, surface:string?, disabled:Flag?, onChange:Change<string>?,
}

export type SwitchProps = {
    id:string?, style:ui.Style?,
    disabled:Flag?, autofocus:boolean?, shortcut:string?,
    model:ui.State<boolean>, onChange:Change<boolean>?,
    label:Text,
}
export type CheckboxProps = {
    id:string?, style:ui.Style?,
    disabled:Flag?, autofocus:boolean?, shortcut:string?,
    model:ui.State<boolean>, onChange:Change<boolean>?,
    text:Text?, label:Text?, surface:string?,
}
export type SwatchProps = {
    id:string?, model:ui.State<string>, value:string, color:Text, label:Text, surface:string?,
    size:number?, disabled:Flag?, shortcut:string?, onChange:Change<string>?,
}
export type FieldProps = {
    id:string?, style:ui.Style?,
    model:ui.State<string>, title:Text?, label:Text?, placeholder:string?, document:string?,
    hint:Text?, invalid:Flag?, autofocus:boolean?, disabled:Flag?, onSubmit:Change<string>?,
    onChange:Change<string>?, width:number?, height:number?, grow:boolean?,
}
export type SearchProps = {
    style:ui.Style?,
    model:ui.State<string>, title:Text?, label:Text?, placeholder:string?, document:string?,
    hint:Text?, invalid:Flag?, autofocus:boolean?, disabled:Flag?, onSubmit:Change<string>?,
    onChange:Change<string>?, width:number?, height:number?, grow:boolean?,
    id:string, clearable:boolean?, clearLabel:Text?,
}

export type SliderProps = {
    id:string?, style:ui.Style?,
    min:number?, max:number?, width:Number?, grow:Flag?, label:Text?, color:Text?,
    model:ui.State<number>, disabled:Flag?, autofocus:boolean?, onChange:Change<number>?,
}
export type ProgressProps = {
    id:string?, style:ui.Style?,
    min:number?, max:number?, width:Number?, grow:Flag?, label:Text?, color:Text?,
    value:Number,
}
export type PaginationProps = {
    id:string, model:ui.State<number>, pages:number, loop:boolean?, showCount:boolean?, countWidth:number?,
    nextLabel:Text?, previousLabel:Text?, size:Size?, round:boolean?, variant:Variant?,
    disabled:Flag?, onChange:Change<number>?,
}
export type CardProps = {
    id:string?, style:ui.Style?,
    [number]:Child, title:Text?, action:Child?, padding:number?, gap:number?, width:Number?,
    height:Number?, grow:Flag?, animate:ui.Animation?,
}
export type RuleProps = {
    id:string?, style:ui.Style?,
    vertical:boolean?, length:number?, color:Text?,
}
export type BadgeProps = {
    id:string?, style:ui.Style?,
    [number]:Text, text:Text?, dot:boolean?, tone:Tone?, round:boolean?, color:Text?, background:Text?,
}
export type AvatarProps = {
    id:string?, style:ui.Style?,
    text:Text?, icon:IconName?, size:number?, color:Text?, background:Text?,
}
export type NoticeProps = {
    id:string?, style:ui.Style?,
    title:Text?, text:Text?, tone:Tone?, icon:IconName?, action:Child?, width:Number?, animate:ui.Animation?,
}
export type EmptyProps = {
    id:string?, style:ui.Style?,
    title:Text, icon:IconName?, text:Text?, action:Child?,
}
export type DisclosureProps = {
    id:string?, style:ui.Style?,
    [number]:Child, title:Text, model:ui.State<boolean>, disabled:Flag?, shortcut:string?,
    onChange:Change<boolean>?, surface:string?, gap:number?,
}
export type SpinnerProps = {
    id:string, size:number?, color:Text?, running:Flag?, label:Text?,
}
export type SparklineProps = {
    id:string?, values:ui.Prop<{number}>, color:Text?, width:number?, height:number?, label:Text?,
}
export type SelectProps = {
    id:string, model:ui.State<string>, expanded:ui.State<boolean>, items:{Item}, placeholder:Text?, label:Text?,
    width:number?, maxVisible:number?, shortcut:string?, disabled:Flag?, autofocus:boolean?, style:ui.Style?,
    onChange:Change<string>?,
}
export type FacetProps = {
    id:string?, label:Text?, width:number?, height:number?, color:Text?, foreground:Text?, shadow:Text?,
}
export type Insets = {top:Number?,bottom:Number?,left:Number?,right:Number?}
export type Viewport = {width:Number,height:Number?,insets:Insets?,regularAt:number?,expandedAt:number?}
export type Layout = {
    width:number,height:number,left:number,right:number,top:number,bottom:number,landscape:boolean,
    size:"compact"|"regular"|"expanded",columns:number,gutter:number,
}
type Renderer = (Layout)->Node
export type AdaptiveProps = {
    id:string?,width:Number,height:Number?,insets:Insets?,regularAt:number?,expandedAt:number?,
    compact:Renderer,regular:Renderer?,expanded:Renderer?,
}
export type SafeAreaProps = {
    id:string?,width:Number,height:Number,grow:boolean?,insets:Insets?,gap:number?,background:Text?,render:Renderer?,[number]:Child,
}
export type AutoGridProps = {
    id:string?,width:Number,gap:number?,minWidth:number?,maxColumns:number?,[number]:Child,
}
export type Pane = Node | ((number)->Node)
export type SplitViewProps = {
    id:string?,width:Number,gap:number?,splitAt:number?,masterWidth:number?,master:Pane,detail:Pane,showDetail:Flag?,
}
export type NavigationBarProps = {
    id:string,title:Text,width:number?,onBack:(()->())?,backLabel:Text?,onAction:(()->())?,icon:IconName?,actionLabel:Text?,
}
export type TabBarProps = {
    id:string,width:number?,model:ui.State<string>,items:{Item},disabled:Flag?,onChange:Change<string>?,
}
export type ListRowProps = {
    id:string?,title:Text,subtitle:Text?,label:Text?,value:Text?,icon:IconName?,width:number?,onClick:(()->())?,
    chevron:boolean?,selected:Flag?,checkmark:boolean?,disabled:Flag?,
}
export type PickerItem = {key:string,text:Text,label:Text?,icon:IconName?,subtitle:Text?,disabled:Flag?}
export type PickerListProps = {
    id:string,model:ui.State<string>,items:{PickerItem},width:number?,disabled:Flag?,onChange:Change<string>?,
}
export type PageControlProps = {
    id:string,model:ui.State<number>,pages:number,visible:number?,labels:{string}?,disabled:Flag?,onChange:Change<number>?,
}
export type BottomSheetProps = {
    id:string,open:ui.State<boolean>,title:Text,width:number?,closeLabel:Text?,onDismiss:(()->())?,[number]:Child,
}
export type SheetItem = {key:string,text:Text,label:Text?,icon:IconName?,destructive:boolean?,disabled:Flag?}
export type ActionSheetProps = {
    id:string,open:ui.State<boolean>,title:Text,width:number?,closeLabel:Text?,onDismiss:(()->())?,
    items:{SheetItem},onSelect:Change<string>,
}
export type KeypadProps = {
    id:string,model:ui.State<string>,width:number?,decimal:boolean?,maxLength:number?,disabled:Flag?,onChange:Change<string>?,
}
export type BreadcrumbProps = {id:string,width:number?,items:{Item},disabled:Flag?,onSelect:Change<string>}
export type StepsProps = {
    id:string,width:number?,items:{Item},model:ui.State<string>,linear:boolean?,disabled:Flag?,onChange:Change<string>?,
}
export type NavItem = {key:string,text:Text,detail:Text?,icon:IconName?,label:Text?,shortcut:string?,disabled:Flag?}
export type SideNavProps = {id:string,width:number?,model:ui.State<string>,items:{NavItem},disabled:Flag?,onChange:Change<string>?}
export type Tool = {key:string,icon:IconName,label:Text,divider:boolean?,disabled:Flag?,shortcut:string?}
export type ToolbarProps = {id:string,width:number?,height:number?,items:{Tool},disabled:Flag?,onSelect:Change<string>}
export type Command = {key:string,text:Text,label:Text?,icon:IconName?,keywords:string?,disabled:Flag?}
export type CommandPaletteProps = {
    id:string,query:ui.State<string>,items:{Command},onSelect:Change<string>,width:number?,limit:number?,
    disabled:Flag?,label:Text?,empty:Text?,placeholder:string?,
}
export type AccordionItem = {key:string,text:Text,content:Child,disabled:Flag?}
export type AccordionProps = {
    id:string,width:number?,model:ui.State<string>,items:{AccordionItem},required:boolean?,disabled:Flag?,onChange:Change<string>?,
}
export type DatePickerProps = {id:string,model:ui.State<string>,width:number?,disabled:Flag?,onChange:Change<string>?}
export type TimePickerProps = {
    id:string,model:ui.State<string>,width:number?,minuteStep:number?,disabled:Flag?,onChange:Change<string>?,
}
export type FilterChipsProps = {
    id:string,model:ui.State<{string}>,items:{Item},disabled:Flag?,max:number?,width:number?,onChange:Change<{string}>?,
}
export type TagInputProps = {
    id:string,model:ui.State<{string}>,draft:ui.State<string>,disabled:Flag?,label:Text?,placeholder:string?,
    width:number?,max:number?,onChange:Change<{string}>?,
}
export type RatingProps = {id:string,model:ui.State<number>,disabled:Flag?,max:number?,clearable:boolean?,onChange:Change<number>?}
export type NumberFieldProps = {
    id:string,model:ui.State<number>,draft:ui.State<string?>,label:Text?,width:number?,min:number?,max:number?,
    step:number?,disabled:Flag?,onChange:Change<number>?,
}
export type InlineEditProps = {
    id:string,model:ui.State<string>,draft:ui.State<string?>,width:number?,disabled:Flag?,label:Text?,onChange:Change<string>?,
}
export type StatisticProps = {
    id:string?,title:Text,value:Text|Number,width:number?,unit:Text?,delta:Number?,deltaUnit:string?,caption:Text?,
}
export type MeterProps = {
    id:string?,label:Text,value:Number,min:number?,max:number?,warningAt:number?,segments:number?,width:number?,height:number?,color:Text?,
}
export type ProgressRingProps = {
    id:string?,label:Text,value:Number,min:number?,max:number?,size:number?,stroke:number?,color:Text?,
}
export type TimelineEvent = {time:Text,title:Text,detail:Text?,current:Flag?}
export type TimelineProps = {id:string?,width:number?,items:{TimelineEvent}}
export type DescriptionListProps = {
    id:string?,width:number?,labelWidth:number?,dividers:boolean?,items:{{label:Text,value:Text}},
}
export type ToastProps = {
    id:string,open:ui.State<boolean>,text:Text,icon:IconName?,actionLabel:Text?,onAction:(()->())?,
    width:number?,closeLabel:Text?,onDismiss:(()->())?,
}
export type QuerySnapshot<T> = {read status:string,read data:T?,read error:string?}
export type QueryStateProps<T> = {
    id:string,result:{read get:(any)->QuerySnapshot<T>},render:(T?)->Node,width:number?,idle:Text?,cancelled:Text?,
    loading:Text?,retryLabel:Text?,retry:(()->())?,
}
return (nil :: any) :: {
    layout:(Viewport)->Layout,
    typeScale:{[string]:{size:number,weight:number,color:string}},
    Select:(SelectProps)->Node, Facet:(FacetProps)->Node,
    theme:(Theme?)->(), palette:(Theme?)->{[string]:string}, icons:{IconName},
    Text:(TextProps)->Node, Icon:(IconProps)->Node, Button:(ButtonProps)->Node,
    IconButton:(IconButtonProps)->Node, Stepper:(StepperProps)->Node,
    Tabs:(GroupProps)->Node, Segmented:(GroupProps)->Node, RadioGroup:(GroupProps)->Node,
    Switch:(SwitchProps)->Node, Checkbox:(CheckboxProps)->Node, Swatch:(SwatchProps)->Node,
    Field:(FieldProps)->Node, Search:(SearchProps)->Node, TextArea:(FieldProps)->Node,
    Slider:(SliderProps)->Node, Progress:(ProgressProps)->Node, Pagination:(PaginationProps)->Node,
    Card:(CardProps)->Node, Rule:(RuleProps?)->Node, Badge:(BadgeProps)->Node, Avatar:(AvatarProps)->Node,
    Notice:(NoticeProps)->Node, Empty:(EmptyProps)->Node, Disclosure:(DisclosureProps)->Node,
    Spinner:(SpinnerProps)->Node, Sparkline:(SparklineProps)->Node,
    Adaptive:(AdaptiveProps)->Node,
    AutoGrid:(AutoGridProps)->Node,
    SplitView:(SplitViewProps)->Node,
    SafeArea:(SafeAreaProps)->Node,
    NavigationBar:(NavigationBarProps)->Node,
    TabBar:(TabBarProps)->Node,
    ListRow:(ListRowProps)->Node,
    PickerList:(PickerListProps)->Node,
    PageControl:(PageControlProps)->Node,
    BottomSheet:(BottomSheetProps)->Node,
    ActionSheet:(ActionSheetProps)->Node,
    Keypad:(KeypadProps)->Node,
    Breadcrumb:(BreadcrumbProps)->Node,
    Steps:(StepsProps)->Node,
    SideNav:(SideNavProps)->Node,
    Toolbar:(ToolbarProps)->Node,
    CommandPalette:(CommandPaletteProps)->Node,
    Accordion:(AccordionProps)->Node,
    DatePicker:(DatePickerProps)->Node,
    TimePicker:(TimePickerProps)->Node,
    FilterChips:(FilterChipsProps)->Node,
    TagInput:(TagInputProps)->Node,
    Rating:(RatingProps)->Node,
    NumberField:(NumberFieldProps)->Node,
    InlineEdit:(InlineEditProps)->Node,
    Statistic:(StatisticProps)->Node,
    Meter:(MeterProps)->Node,
    ProgressRing:(ProgressRingProps)->Node,
    Timeline:(TimelineProps)->Node,
    DescriptionList:(DescriptionListProps)->Node,
    Toast:(ToastProps)->Node,
    QueryState:<T>(QueryStateProps<T>)->Node,
}
